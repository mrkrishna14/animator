//// Drawing a program: call its draw function on the shape slider's value and
//// convert the list it returns into the Paths the animator renders.
////
//// The user's integers become the Float fields the geometry needs.

import errors.{type EvalError, BadDrawing, PathLimit}
import evaluator.{type GlobalFrame, type Value, VData, VInt, VList}
import gleam/int
import gleam/list
import gleam/result
import limits
import shape.{
  type Path, type Point, type Shape, Arc, Circle, ColorArc, ColorCircle,
  ColorLine, ColorPolygon, ColorQuad, Line, Path, Point, Polygon, Quad,
}

/// Call the program's draw function on shape_slider, returning its list of
/// paths or the evaluation error, so the app can show failures.
pub fn try_draw(
  shape_slider: Int,
  global: GlobalFrame,
) -> Result(List(Path), EvalError) {
  case evaluator.run("draw", [VInt(shape_slider)], global) {
    Ok(VList(items)) ->
      // The step allowance bounds what evaluation can build, but the
      // renderer redraws every path each frame, so a finished drawing is
      // also capped.
      case list.length(items) > limits.path_limit {
        True -> Error(PathLimit)
        False -> list.try_map(items, to_path)
      }
    Ok(_) -> Error(BadDrawing("return value of draw is not a list"))
    Error(err) -> Error(err)
  }
}

fn to_path(v: Value) -> Result(Path, EvalError) {
  case v {
    VData("Path", [shape, VInt(start), VInt(end), VInt(thickness)]) -> {
      use s <- result.try(to_shape(shape))
      Ok(Path(
        s,
        int.to_float(start),
        int.to_float(end),
        int.to_float(thickness),
      ))
    }
    _ -> Error(BadDrawing("some element is not a well-formed path"))
  }
}

fn to_shape(v: Value) -> Result(Shape, EvalError) {
  case v {
    VData("Line", [start, end]) -> {
      use a <- result.try(to_point(start))
      use b <- result.try(to_point(end))
      Ok(Line(a, b))
    }
    VData("Circle", [center, radius]) -> {
      use c <- result.try(to_point(center))
      use r <- result.try(to_number(radius))
      Ok(Circle(c, r))
    }
    VData("Polygon", [points]) -> {
      use pts <- result.try(to_points(points))
      Ok(Polygon(pts))
    }
    VData("Quad", [start, control, end]) -> {
      use a <- result.try(to_point(start))
      use c <- result.try(to_point(control))
      use b <- result.try(to_point(end))
      Ok(Quad(a, c, b))
    }
    VData("Arc", [center, radius, from, to]) -> {
      use c <- result.try(to_point(center))
      use r <- result.try(to_number(radius))
      use a0 <- result.try(to_number(from))
      use a1 <- result.try(to_number(to))
      Ok(Arc(c, r, a0, a1))
    }
    VData("ColorLine", [start, end, color]) -> {
      use a <- result.try(to_point(start))
      use b <- result.try(to_point(end))
      use css <- result.try(to_css_color(color))
      Ok(ColorLine(a, b, css))
    }
    VData("ColorCircle", [center, radius, color]) -> {
      use c <- result.try(to_point(center))
      use r <- result.try(to_number(radius))
      use css <- result.try(to_css_color(color))
      Ok(ColorCircle(c, r, css))
    }
    VData("ColorPolygon", [points, color]) -> {
      use pts <- result.try(to_points(points))
      use css <- result.try(to_css_color(color))
      Ok(ColorPolygon(pts, css))
    }
    VData("ColorQuad", [start, control, end, color]) -> {
      use a <- result.try(to_point(start))
      use c <- result.try(to_point(control))
      use b <- result.try(to_point(end))
      use css <- result.try(to_css_color(color))
      Ok(ColorQuad(a, c, b, css))
    }
    VData("ColorArc", [center, radius, from, to, color]) -> {
      use c <- result.try(to_point(center))
      use r <- result.try(to_number(radius))
      use a0 <- result.try(to_number(from))
      use a1 <- result.try(to_number(to))
      use css <- result.try(to_css_color(color))
      Ok(ColorArc(c, r, a0, a1, css))
    }
    _ -> Error(BadDrawing("a Path's shape must be a recognized shape"))
  }
}

fn to_point(v: Value) -> Result(Point, EvalError) {
  case v {
    VData("Point", [VInt(x), VInt(y)]) ->
      Ok(Point(int.to_float(x), int.to_float(y)))
    _ -> Error(BadDrawing("expected a Point"))
  }
}

fn to_points(v: Value) -> Result(List(Point), EvalError) {
  case v {
    VList(items) -> list.try_map(items, to_point)
    _ -> Error(BadDrawing("expected a list of Points"))
  }
}

fn to_number(v: Value) -> Result(Float, EvalError) {
  case v {
    VInt(n) -> Ok(int.to_float(n))
    _ -> Error(BadDrawing("expected an Int"))
  }
}

fn to_css_color(v: Value) -> Result(String, EvalError) {
  case v {
    VData("Color", [VInt(h), VInt(s), VInt(l)]) ->
      Ok(
        "hsl("
        <> int.to_string(h)
        <> ", "
        <> int.to_string(s)
        <> "%, "
        <> int.to_string(l)
        <> "%)",
      )
    VInt(h) -> Ok("hsl(" <> int.to_string(h) <> ", 72%, 58%)")
    _ -> Error(BadDrawing("expected a Color or a hue int"))
  }
}
