//// The drawing Path types produced by the evaluator and rendered by the
//// animator.
////
//// The canvas maps a 1000-wide box centred on the origin onto its full size, and
//// x, y, and thickness are all in those units.

/// A point in world coordinates.
pub type Point {
  Point(x: Float, y: Float)
}

pub type Shape {
  Line(start: Point, end: Point)
  Circle(center: Point, radius: Float)
  Polygon(points: List(Point))
  Quad(start: Point, control: Point, end: Point)
  Arc(center: Point, radius: Float, from: Float, to: Float)
  ColorLine(start: Point, end: Point, color: String)
  ColorCircle(center: Point, radius: Float, color: String)
  ColorPolygon(points: List(Point), color: String)
  ColorQuad(start: Point, control: Point, end: Point, color: String)
  ColorArc(
    center: Point,
    radius: Float,
    from: Float,
    to: Float,
    color: String,
  )
}

pub type Path {
  // start and end are the times (in tenths of a second) between which the path is
  // drawn: the reveal runs linearly from nothing at start to the complete shape at
  // end. A path with end <= start appears complete the moment it starts.
  Path(shape: Shape, start: Float, end: Float, thickness: Float)
}
