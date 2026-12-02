//// Trigonometry in degrees, shared by the renderer (curves) and the built-ins
//// (polar and firework). Angles run clockwise on screen, since y grows downward.

import shape.{type Point, Point}

const pi = 3.141592653589793

@external(javascript, "./geometry_ffi.mjs", "sin")
fn sin(radians: Float) -> Float

@external(javascript, "./geometry_ffi.mjs", "cos")
fn cos(radians: Float) -> Float

/// The point radius away from center in the direction degrees (0 is right,
/// 90 is down).
pub fn polar(center: Point, radius: Float, degrees: Float) -> Point {
  let radians = degrees *. pi /. 180.0
  Point(center.x +. radius *. cos(radians), center.y +. radius *. sin(radians))
}
