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
    "rainbow_vortex",
    "// Extension demo: Arc, Circle, Colored, hue, and named colors.
// The shape slider twists each ring further than the one inside it.
fn draw(shape_slider: Int) -> List(Path) {
  let center = Path(Colored(Circle(Point(0, 0), 20), white), 0, 10, 6)
  [center, ..rings(0, 16, shape_slider)]
}

fn rings(i: Int, n: Int, twist: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let start = i * twist
      let arc = Arc(Point(0, 0), 40 + i * 25, start, start + 270)
      [
        Path(Colored(arc, hue(i * 22)), i * 3, i * 3 + 15, 8),
        ..rings(i + 1, n, twist)
      ]
    }
  }
}
",
  ),
  #(
    "fireworks_show",
    "// Extension demo: firework and polar, under a crescent moon.
// The shape slider sets how many fireworks launch.
fn draw(shape_slider: Int) -> List(Path) {
  let count = 2 + shape_slider / 12
  list.flatten([moon(), stars(0, 6), show(0, count)])
}

// Each firework gets a spread-out spot, size, and launch time.
fn show(i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let x = i * 337 % 700 - 350
      let y = i * 151 % 250 - 300
      let size = 80 + i % 3 * 35
      let rays = 12 + i % 2 * 8
      list.append(firework(Point(x, y), size, rays, 10 + i * 9), show(i + 1, n))
    }
  }
}

fn moon() -> List(Path) {
  [Path(Colored(Arc(Point(380, -380), 50, 100, 330), yellow), 0, 10, 10)]
}

// Small five-pointed stars, each traced through every second point.
fn stars(i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let c = Point(i * 173 % 900 - 450, i * 97 % 300 - 470)
      list.append(star(c, 12, 0), stars(i + 1, n))
    }
  }
}

fn star(c: Point, r: Int, k: Int) -> List(Path) {
  case k == 5 {
    True -> []
    False -> {
      let a = polar(c, r, k * 144 - 90)
      let b = polar(c, r, k * 144 + 54)
      [Path(Colored(Line(a, b), white), k, k + 1, 2), ..star(c, r, k + 1)]
    }
  }
}
",
  ),
]
