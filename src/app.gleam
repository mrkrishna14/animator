//// Animator -- an application for program-generated drawings.

import builtins
import data.{type Library}
import drawing
import editor
import errors
import gleam/float
import gleam/int
import gleam/list
import gleam/result
import lustre
import lustre/attribute as attr
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/event
import parser
import render
import shape.{type Path}

/// Your app's public address, once you've deployed it in Problem 13, such as
/// "https://your-username.github.io/animator/".
pub const public_url = "https://mrkrishna14.github.io/animator/"

/// Set to True if you would like your app's URL included in the course gallery.
pub const include_app_in_gallery = False

/// A link to your video from Problem 14, which anyone with the link can watch.
pub const video_url = ""

/// Set to True if you would like your video included in the course gallery.
pub const include_video_in_gallery = False

// ── Model ──────────────────────────────────────────────────────────────────────

pub type Model {
  Model(
    // The code in the editor.
    source: String,
    // Whether the code editor is shown.
    code_open: Bool,
    error: String,
    shape_slider: Int,
    speed: Float,
    paused: Bool,
    wedges: Int,
    library: Library,
  )
}

pub type Msg {
  SetCode(String)
  ToggleCode
  SetShape(Int)
  SetSpeed(Float)
  SelectDrawing(String)
  TogglePause
  ResetClock
  SetWedges(Int)
}

// ── Init ───────────────────────────────────────────────────────────────────────

pub fn init(_flags: Nil) -> #(Model, Effect(Msg)) {
  let library = data.load()
  let source = data.current_source(library)
  let model =
    Model(
      source: source,
      code_open: True,
      error: "",
      shape_slider: 50,
      speed: 1.0,
      paused: False,
      wedges: 1,
      library: library,
    )
  #(
    model,
    effect.batch([
      editor.mount(source, SetCode),
      effect.from(fn(dispatch) { dispatch(SetCode(source)) }),
    ]),
  )
}

// Parse and evaluate a draw function at the given shape-slider value, returning
// the rendered paths on success, or a human-readable message on failure.
fn run_source(shape_slider: Int, source: String) -> Result(List(Path), String) {
  case parser.parse_program(source, builtins.global_frame()) {
    Error(msg) -> Error(msg)
    Ok(program) ->
      drawing.try_draw(shape_slider, program)
      // Convert Error(EvalError) to Error(String) with a useful error message.
      |> result.map_error(errors.error_message)
  }
}

// ── Update ─────────────────────────────────────────────────────────────────────

pub fn update(model: Model, msg: Msg) -> #(Model, Effect(Msg)) {
  case msg {
    ToggleCode -> #(Model(..model, code_open: !model.code_open), effect.none())

    SetCode(text) -> apply_source(model, text, True)

    SetShape(value) ->
      apply_source(Model(..model, shape_slider: clamp_shape(value)), model.source, False)

    SetSpeed(rate) -> {
      let model = Model(..model, speed: rate, paused: False)
      #(model, speed_effect(model))
    }

    SelectDrawing(name) -> select_drawing(model, name)

    TogglePause -> {
      let model = Model(..model, paused: !model.paused)
      #(model, speed_effect(model))
    }

    ResetClock -> #(model, effect.from(fn(_) { render.reset_clock() }))

    SetWedges(n) -> {
      let wedges = clamp_wedges(n)
      let model = Model(..model, wedges: wedges)
      #(model, effect.from(fn(_) { render.set_kaleidoscope(wedges) }))
    }
  }
}

fn select_drawing(model: Model, name: String) -> #(Model, Effect(Msg)) {
  case name == data.new_option {
    True -> create_drawing(model)
    False ->
      case name == model.library.current {
        True -> #(model, effect.none())
        False -> {
          let library = data.select_drawing(model.library, name)
          data.save(library)
          let source = data.current_source(library)
          let model = Model(..model, library: library, source: source)
          #(
            model,
            effect.batch([
              editor.mount(source, SetCode),
              effect.from(fn(dispatch) { dispatch(SetCode(source)) }),
            ]),
          )
        }
      }
  }
}

fn create_drawing(model: Model) -> #(Model, Effect(Msg)) {
  case data.ask_new_drawing_name() {
    "" -> #(model, effect.none())
    name -> {
      let source = data.new_drawing_source()
      let library = data.add_drawing(model.library, name, source)
      data.save(library)
      let model = Model(..model, library: library, source: source)
      #(
        model,
        effect.batch([
          editor.mount(source, SetCode),
          effect.from(fn(dispatch) { dispatch(SetCode(source)) }),
        ]),
      )
    }
  }
}

fn apply_source(
  model: Model,
  source: String,
  reset: Bool,
) -> #(Model, Effect(Msg)) {
  let library = data.update_current_source(model.library, source)
  data.save(library)
  case run_source(model.shape_slider, source) {
    Ok(paths) -> {
      let model = Model(..model, source: source, error: "", library: library)
      #(model, scene_effect(model, paths, reset))
    }
    Error(msg) -> {
      let model = Model(..model, source: source, error: msg, library: library)
      #(model, scene_effect(model, [], reset))
    }
  }
}

fn scene_effect(
  model: Model,
  paths: List(Path),
  reset: Bool,
) -> Effect(Msg) {
  let rendered =
    list.index_map(paths, fn(path, i) { render.render_path(path, palette(i)) })
  let speed = playback_rate(model)
  let wedges = model.wedges
  effect.from(fn(_) {
    case reset {
      True -> render.reset_clock()
      False -> Nil
    }
    render.set_speed(speed)
    render.set_kaleidoscope(wedges)
    render.set_drawing(rendered)
  })
}

fn speed_effect(model: Model) -> Effect(Msg) {
  let speed = playback_rate(model)
  effect.from(fn(_) { render.set_speed(speed) })
}

fn playback_rate(model: Model) -> Float {
  case model.paused {
    True -> 0.0
    False -> model.speed
  }
}

fn palette(index: Int) -> String {
  let hue = { index * 47 + 18 } % 360
  "hsl(" <> int.to_string(hue) <> ", 72%, 58%)"
}

fn clamp_shape(value: Int) -> Int {
  case value < 0 {
    True -> 0
    False ->
      case value > 100 {
        True -> 100
        False -> value
      }
  }
}

fn clamp_wedges(value: Int) -> Int {
  case value < 1 {
    True -> 1
    False ->
      case value > 12 {
        True -> 12
        False -> value
      }
  }
}

fn parse_float(text: String) -> Float {
  case float.parse(text) {
    Ok(value) -> value
    Error(_) ->
      case int.parse(text) {
        Ok(n) -> int.to_float(n)
        Error(_) -> 1.0
      }
  }
}

// ── View ──────────────────────────────────────────────────────────────────
//
// Two side-by-side panes: the code editor on the left and its rendered output on
// the right. The code column can be hidden to expand the right pane.

pub fn view(model: Model) -> Element(Msg) {
  let app_class = case model.code_open {
    True -> "app"
    False -> "app code-hidden"
  }
  // The code column still exists even when hidden (CSS collapses it) so the
  // mounted CodeMirror editor keeps its state across show/hide.
  html.div([attr.class(app_class)], [
    html.div([attr.class("code-col")], [
      editor.view_panel(ToggleCode),
    ]),
    view_anim(model),
  ])
}

fn view_anim(model: Model) -> Element(Msg) {
  html.div([attr.class("canvas-area")], [
    view_reveal_code(model),
    view_controls(model),
    html.canvas([
      attr.id("animation-canvas"),
      attr.class("canvas"),
      attr.attribute("aria-label", "animation"),
    ]),
    view_error(model),
  ])
}

fn view_controls(model: Model) -> Element(Msg) {
  html.div([attr.class("controls")], [
    html.label([attr.class("control")], [
      html.span([attr.class("control-label")], [html.text("drawing")]),
      view_drawing_select(model),
    ]),
    view_shape_slider(model),
    view_speed_slider(model),
    view_wedges_slider(model),
    html.div([attr.class("playback")], [
      html.button(
        [
          attr.class("icon-btn"),
          attr.attribute("title", case model.paused {
            True -> "Play"
            False -> "Pause"
          }),
          event.on_click(TogglePause),
        ],
        [
          html.text(case model.paused {
            True -> "Play"
            False -> "Pause"
          }),
        ],
      ),
      html.button(
        [
          attr.class("icon-btn"),
          attr.attribute("title", "Reset animation"),
          event.on_click(ResetClock),
        ],
        [html.text("Reset")],
      ),
    ]),
  ])
}

fn view_drawing_select(model: Model) -> Element(Msg) {
  let options =
    list.append(
      list.map(model.library.drawings, fn(drawing) {
        html.option(
          [
            attr.value(drawing.name),
            attr.selected(drawing.name == model.library.current),
          ],
          drawing.name,
        )
      }),
      [
        html.option([attr.value(data.new_option)], "+ New drawing…"),
      ],
    )
  html.select(
    [
      attr.class("drawing-select"),
      attr.attribute("data-test-id", "drawing-select"),
      event.on_input(SelectDrawing),
      event.on_change(SelectDrawing),
    ],
    options,
  )
}

fn view_shape_slider(model: Model) -> Element(Msg) {
  html.label([attr.class("control")], [
    html.span([attr.class("control-label")], [
      html.text("shape " <> int.to_string(model.shape_slider)),
    ]),
    html.input([
      attr.type_("range"),
      attr.min("0"),
      attr.max("100"),
      attr.step("1"),
      attr.value(int.to_string(model.shape_slider)),
      attr.attribute("data-test-id", "shape-slider"),
      event.on_input(fn(text) {
        case int.parse(text) {
          Ok(n) -> SetShape(n)
          Error(_) -> SetShape(0)
        }
      }),
    ]),
  ])
}

fn view_speed_slider(model: Model) -> Element(Msg) {
  html.label([attr.class("control")], [
    html.span([attr.class("control-label")], [
      html.text("speed " <> float.to_string(model.speed)),
    ]),
    html.input([
      attr.type_("range"),
      attr.min("-3"),
      attr.max("3"),
      attr.step("0.1"),
      attr.value(float.to_string(model.speed)),
      attr.attribute("data-test-id", "speed-slider"),
      event.on_input(fn(text) { SetSpeed(parse_float(text)) }),
    ]),
  ])
}

fn view_wedges_slider(model: Model) -> Element(Msg) {
  let label = case model.wedges {
    1 -> "kaleidoscope off"
    n -> "wedges " <> int.to_string(n)
  }
  html.label([attr.class("control")], [
    html.span([attr.class("control-label")], [html.text(label)]),
    html.input([
      attr.type_("range"),
      attr.min("1"),
      attr.max("12"),
      attr.step("1"),
      attr.value(int.to_string(model.wedges)),
      event.on_input(fn(text) {
        case int.parse(text) {
          Ok(n) -> SetWedges(n)
          Error(_) -> SetWedges(1)
        }
      }),
    ]),
  ])
}

fn view_error(model: Model) -> Element(Msg) {
  case model.error {
    "" -> element.none()
    msg ->
      html.pre([attr.class("error-banner")], [html.text(msg)])
  }
}

// The button that brings the code column back, overlaid on the top-left of the
// right pane. Nothing is rendered while the column is already showing (its own
// header holds the button that hides it).
fn view_reveal_code(model: Model) -> Element(Msg) {
  case model.code_open {
    True -> element.none()
    False ->
      html.button(
        [
          attr.class("icon-btn reveal-code"),
          attr.attribute("title", "Show code"),
          event.on_click(ToggleCode),
        ],
        [html.text("⟩")],
      )
  }
}

// ── Main ───────────────────────────────────────────────────────────────────────

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)
  Nil
}
