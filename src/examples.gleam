//// The drawings that a browser with no saved library starts with: each one's
//// name and source.

pub const all = [
  #(
    "fan",
    "fn draw(shape_slider: Int) -> List(Path) {
  fan(30, Point(-200, -200))
}

fn fan(n: Int, start: Point) -> List(Path) {
  case n > 0 {
    True -> [Path(Line(start, Point(n * 10, 200)), 0, 30, 3), ..fan(n - 1, start)]
    False -> []
  }
}
",
  ),
  #(
    "square_spiral",
    "fn draw(shape_slider: Int) -> List(Path) {
  let turns = 20 + shape_slider / 4
  spiral(Point(0, 0), Point(1, 0), 0, turns)
}

fn spiral(p: Point, d: Point, i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let len = { i / 2 + 1 } * 24
      let q = Point(p.x + d.x * len, p.y + d.y * len)
      [
        Path(Line(p, q), i * 3, i * 3 + 3, 3),
        ..spiral(q, Point(0 - d.y, d.x), i + 1, n)
      ]
    }
  }
}
",
  ),
  #(
    "string_art",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 8 + shape_slider / 10
  list.flatten([
    quadrant(1, 1, n, 0),
    quadrant(-1, 1, n, n + 1),
    quadrant(-1, -1, n, { n + 1 } * 2),
    quadrant(1, -1, n, { n + 1 } * 3),
  ])
}

fn quadrant(sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  strings(0, sx, sy, n, base)
}

fn strings(i: Int, sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  case i > n {
    True -> []
    False -> {
      let a = Point(sx * 420 * i / n, 0)
      let b = Point(0, sy * 420 * { n - i } / n)
      let t = { base + i } * 2
      [Path(Line(a, b), t, t + 8, 2), ..strings(i + 1, sx, sy, n, base)]
    }
  }
}
",
  ),
  #(
    "tree",
    "fn draw(shape_slider: Int) -> List(Path) {
  let depth = 4 + shape_slider / 20
  branch(Point(0, 420), Point(0, -220), 0, depth)
}

fn branch(p: Point, d: Point, level: Int, depth: Int) -> List(Path) {
  case level == depth {
    True -> []
    False -> {
      let q = Point(p.x + d.x, p.y + d.y)
      let left = Point({ d.x - d.y } / 2, { d.y + d.x } / 2)
      let right = Point({ d.x + d.y } / 2, { d.y - d.x } / 2)
      [
        Path(Line(p, q), level * 4, level * 4 + 4, depth - level),
        ..list.append(
          branch(q, left, level + 1, depth),
          branch(q, right, level + 1, depth),
        )
      ]
    }
  }
}
",
  ),
  #(
    "rose_window",
    "fn draw(shape_slider: Int) -> List(Path) {
  let petals = 6 + shape_slider / 14
  list.append(
    [
      Path(ColorCircle(Point(0, 0), 90, Color(42, 55, 48)), 0, 10, 7),
      Path(ColorCircle(Point(0, 0), 36, Color(12, 70, 42)), 4, 12, 6),
    ],
    list.append(petals_ring(petals, 0), spokes(petals, 0)),
  )
}

fn petals_ring(n: Int, i: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let deg = i * 360 / n
      let x = cos1000(deg) * 250 / 1000
      let y = sin1000(deg) * 250 / 1000
      let hue = 12 + i * 300 / n
      [
        Path(ColorCircle(Point(x, y), 88, Color(hue, 62, 50)), i + 8, i + 18, 6),
        ..petals_ring(n, i + 1)
      ]
    }
  }
}

fn spokes(n: Int, i: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let deg = i * 360 / n
      let x = cos1000(deg) * 420 / 1000
      let y = sin1000(deg) * 420 / 1000
      [
        Path(ColorLine(Point(0, 0), Point(x, y), Color(32, 18, 16)), i, i + 10, 8),
        Path(ColorArc(Point(0, 0), 400, deg - 8, deg + 8, Color(40, 30, 70)), i + 12, i + 20, 4),
        ..spokes(n, i + 1)
      ]
    }
  }
}
",
  ),
]
