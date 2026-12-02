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
  // A full circle, traced clockwise from its rightmost point.
  Circle(center: Point, radius: Float)
  // Part of a circle, traced from start_angle to end_angle, in degrees
  // clockwise from the positive x-axis (y grows downward on screen).
  Arc(center: Point, radius: Float, start_angle: Float, end_angle: Float)
  // Another shape drawn in a chosen CSS colour instead of the app's palette.
  Colored(shape: Shape, color: String)
}

pub type Path {
  // start and end are the times (in tenths of a second) between which the path is
  // drawn: the reveal runs linearly from nothing at start to the complete shape at
  // end. A path with end <= start appears complete the moment it starts.
  Path(shape: Shape, start: Float, end: Float, thickness: Float)
}
