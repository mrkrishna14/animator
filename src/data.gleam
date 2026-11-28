//// The library of saved drawings. A drawing is a name and the source of its draw
//// function.

import examples
import gleam/dynamic/decode
import gleam/int
import gleam/json
import gleam/list
import gleam/result
import gleam/string

// ── localStorage (data_ffi.mjs) ───────────────────────────────────────────────

/// The string stored in localStorage under key, or an Error if there isn't one.
@external(javascript, "./data_ffi.mjs", "storageGet")
pub fn storage_get(key: String) -> Result(String, Nil)

/// Store value in localStorage under key, replacing anything already there. If that
/// isn't possible, this logs the reason to the browser console.
@external(javascript, "./data_ffi.mjs", "storageSet")
pub fn storage_set(key: String, value: String) -> Nil

// ── The new-drawing prompt (data_ffi.mjs) ─────────────────────────────────────

/// Prompt the user to name a new drawing; "" (empty string) means they
/// cancelled or left it blank.
@external(javascript, "./data_ffi.mjs", "promptDrawingName")
pub fn prompt_drawing_name() -> String

// ── Library ───────────────────────────────────────────────────────────────────

const storage_key = "animator-library"

/// Sentinel `<option>` value that asks for a new drawing's name.
pub const new_option = "__new__"

pub type Drawing {
  Drawing(name: String, source: String)
}

pub type Library {
  Library(current: String, drawings: List(Drawing))
}

const starter_source = "fn draw(shape_slider: Int) -> List(Path) {
  [Path(Line(Point(0, 0), Point(200, 150)), 0, 10, 3)]
}
"

/// The examples, with the first one selected — used when localStorage is empty
/// or unreadable.
pub fn default_library() -> Library {
  let drawings =
    list.map(examples.all, fn(pair) {
      let #(name, source) = pair
      Drawing(name, source)
    })
  Library(current: first_name(drawings), drawings: drawings)
}

/// Restore the library from localStorage, or start from the examples.
pub fn load() -> Library {
  case storage_get(storage_key) {
    Ok(text) ->
      case decode_library(text) {
        Ok(library) -> sanitize(library)
        Error(_) -> default_library()
      }
    Error(_) -> default_library()
  }
}

/// Write the library to localStorage, including each drawing's source as text.
pub fn save(library: Library) -> Nil {
  storage_set(storage_key, encode_library(library))
}

/// Source of the selected drawing, or empty if the library has none.
pub fn current_source(library: Library) -> String {
  current_drawing(library).source
}

/// Replace the selected drawing's source (what the editor is showing).
pub fn update_current_source(library: Library, source: String) -> Library {
  Library(
    library.current,
    list.map(library.drawings, fn(drawing) {
      case drawing.name == library.current {
        True -> Drawing(..drawing, source: source)
        False -> drawing
      }
    }),
  )
}

/// Select an existing drawing by name. Unknown names are ignored.
pub fn select_drawing(library: Library, name: String) -> Library {
  case list.any(library.drawings, fn(d) { d.name == name }) {
    True -> Library(..library, current: name)
    False -> library
  }
}

/// Append a named drawing and select it. Duplicate names get a numeric suffix.
pub fn add_drawing(library: Library, name: String, source: String) -> Library {
  let name = unique_name(library.drawings, name)
  Library(name, list.append(library.drawings, [Drawing(name, source)]))
}

/// Default source for a drawing the user just created.
pub fn new_drawing_source() -> String {
  starter_source
}

fn current_drawing(library: Library) -> Drawing {
  case list.find(library.drawings, fn(d) { d.name == library.current }) {
    Ok(drawing) -> drawing
    Error(_) ->
      case library.drawings {
        [drawing, ..] -> drawing
        [] -> Drawing("untitled", starter_source)
      }
  }
}

fn first_name(drawings: List(Drawing)) -> String {
  case drawings {
    [drawing, ..] -> drawing.name
    [] -> "untitled"
  }
}

fn sanitize(library: Library) -> Library {
  case library.drawings {
    [] -> default_library()
    _ ->
      case list.any(library.drawings, fn(d) { d.name == library.current }) {
        True -> library
        False -> Library(..library, current: first_name(library.drawings))
      }
  }
}

fn unique_name(drawings: List(Drawing), wanted: String) -> String {
  unique_name_loop(drawings, wanted, 1)
}

fn unique_name_loop(
  drawings: List(Drawing),
  wanted: String,
  n: Int,
) -> String {
  let candidate = case n {
    1 -> wanted
    _ -> wanted <> " " <> int.to_string(n)
  }
  case list.any(drawings, fn(d) { d.name == candidate }) {
    True -> unique_name_loop(drawings, wanted, n + 1)
    False -> candidate
  }
}

fn encode_library(library: Library) -> String {
  json.object([
    #("current", json.string(library.current)),
    #(
      "drawings",
      json.array(library.drawings, fn(drawing) {
        json.object([
          #("name", json.string(drawing.name)),
          #("source", json.string(drawing.source)),
        ])
      }),
    ),
  ])
  |> json.to_string
}

fn decode_library(text: String) -> Result(Library, Nil) {
  json.parse(from: text, using: library_decoder())
  |> result.replace_error(Nil)
}

fn library_decoder() -> decode.Decoder(Library) {
  use current <- decode.field("current", decode.string)
  use drawings <- decode.field("drawings", decode.list(drawing_decoder()))
  decode.success(Library(current, drawings))
}

fn drawing_decoder() -> decode.Decoder(Drawing) {
  use name <- decode.field("name", decode.string)
  use source <- decode.field("source", decode.string)
  decode.success(Drawing(name, source))
}

/// Trimmed name from the prompt, or "" if the user cancelled / left it blank.
pub fn ask_new_drawing_name() -> String {
  string.trim(prompt_drawing_name())
}
