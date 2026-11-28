//// Convert each shape into a list of points called a RenderPath.

import gleam/int
import gleam/list
import shape.{
  type Path, type Point, Arc, Circle, ColorArc, ColorCircle, ColorLine,
  ColorPolygon, ColorQuad, Line, Point, Polygon, Quad,
}

/// One path as canvas.mjs setDrawing consumes it (field by field): the
/// polyline, stroke colour/width, and the start and end times (in tenths of a second)
/// between which the reveal runs — so the renderer's clock needs no shape
/// knowledge.
pub type RenderPath {
  RenderPath(
    points: List(Point),
    thickness: Float,
    color: String,
    start: Float,
    end: Float,
    filled: Bool,
  )
}

// ── The canvas (canvas.mjs) ───────────────────────────────────────────────────

/// Replace the drawing being animated in the page's
/// `<canvas id="animation-canvas">` element. If that element doesn't appear within
/// about 10 seconds, this logs an error to the browser console. This keeps the
/// current time, so a drawing that replaces a finished one appears complete. To
/// animate it from the start, also call reset_clock.
@external(javascript, "./canvas.mjs", "setDrawing")
pub fn set_drawing(paths: List(RenderPath)) -> Nil

/// Set the animation's speed, as a multiple of its normal speed: 1.0 is normal and
/// is where it starts, 0.0 pauses, and a negative rate plays it backward.
/// Time stops at the start of the drawing and when its last path finishes, so
/// playing a finished drawing again takes a call to reset_clock.
@external(javascript, "./canvas.mjs", "setSpeed")
pub fn set_speed(rate: Float) -> Nil

/// Jump the animation back to its start, where the canvas is empty.
@external(javascript, "./canvas.mjs", "resetClock")
pub fn reset_clock() -> Nil

/// How many kaleidoscope wedges to draw around the origin. 1 is a plain drawing.
@external(javascript, "./canvas.mjs", "setKaleidoscope")
pub fn set_kaleidoscope(wedges: Int) -> Nil

@external(javascript, "./math_ffi.mjs", "sin")
fn sin(x: Float) -> Float

@external(javascript, "./math_ffi.mjs", "cos")
fn cos(x: Float) -> Float

const tau = 6.283185307179586

const pi = 3.141592653589793

pub fn render_path(path: Path, color: String) -> RenderPath {
  case path.shape {
    Line(a, b) ->
      stroke([a, b], path, color)
    Circle(center, radius) ->
      fill(circle_points(center, radius), path, color)
    Polygon(points) -> fill(close_loop(points), path, color)
    Quad(a, c, b) -> stroke(quad_points(a, c, b), path, color)
    Arc(center, radius, from, to) ->
      stroke(arc_points(center, radius, from, to), path, color)
    ColorLine(a, b, css) -> stroke([a, b], path, css)
    ColorCircle(center, radius, css) ->
      fill(circle_points(center, radius), path, css)
    ColorPolygon(points, css) -> fill(close_loop(points), path, css)
    ColorQuad(a, c, b, css) -> stroke(quad_points(a, c, b), path, css)
    ColorArc(center, radius, from, to, css) ->
      stroke(arc_points(center, radius, from, to), path, css)
  }
}

fn stroke(points: List(Point), path: Path, color: String) -> RenderPath {
  RenderPath(points, path.thickness, color, path.start, path.end, False)
}

fn fill(points: List(Point), path: Path, color: String) -> RenderPath {
  RenderPath(points, path.thickness, color, path.start, path.end, True)
}

fn close_loop(points: List(Point)) -> List(Point) {
  case points {
    [first, ..] -> list.append(points, [first])
    [] -> []
  }
}

fn circle_points(center: Point, radius: Float) -> List(Point) {
  sample_arc(center, radius, 0.0, tau, 64)
}

fn arc_points(
  center: Point,
  radius: Float,
  from_deg: Float,
  to_deg: Float,
) -> List(Point) {
  sample_arc(
    center,
    radius,
    deg_to_rad(from_deg),
    deg_to_rad(to_deg -. from_deg),
    48,
  )
}

fn deg_to_rad(deg: Float) -> Float {
  deg *. pi /. 180.0
}

fn sample_arc(
  center: Point,
  radius: Float,
  from: Float,
  span: Float,
  n: Int,
) -> List(Point) {
  sample_arc_loop(center, radius, from, span, n, 0, [])
}

fn sample_arc_loop(
  center: Point,
  radius: Float,
  from: Float,
  span: Float,
  n: Int,
  i: Int,
  acc: List(Point),
) -> List(Point) {
  case i > n {
    True -> list.reverse(acc)
    False -> {
      let t = int.to_float(i) /. int.to_float(n)
      let angle = from +. span *. t
      let point =
        Point(
          center.x +. radius *. cos(angle),
          center.y +. radius *. sin(angle),
        )
      sample_arc_loop(center, radius, from, span, n, i + 1, [point, ..acc])
    }
  }
}

fn quad_points(a: Point, c: Point, b: Point) -> List(Point) {
  quad_loop(a, c, b, 32, 0, [])
}

fn quad_loop(
  a: Point,
  c: Point,
  b: Point,
  n: Int,
  i: Int,
  acc: List(Point),
) -> List(Point) {
  case i > n {
    True -> list.reverse(acc)
    False -> {
      let t = int.to_float(i) /. int.to_float(n)
      let mt = 1.0 -. t
      let point =
        Point(
          mt *. mt *. a.x +. 2.0 *. mt *. t *. c.x +. t *. t *. b.x,
          mt *. mt *. a.y +. 2.0 *. mt *. t *. c.y +. t *. t *. b.y,
        )
      quad_loop(a, c, b, n, i + 1, [point, ..acc])
    }
  }
}
