//// Convert each shape into a list of points called a RenderPath.

import gleam/float
import gleam/int
import shape.{type Path, type Point, Arc, Circle, Colored, Line, Path, Point}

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

/// Convert a Path to the points the canvas strokes, drawn in color unless its
/// shape chooses its own with Colored.
pub fn render_path(path: Path, color: String) -> RenderPath {
  case path.shape {
    Line(a, b) ->
      RenderPath([a, b], path.thickness, color, path.start, path.end)
    Circle(center, radius) ->
      RenderPath(
        arc_points(center, radius, 0.0, 360.0),
        path.thickness,
        color,
        path.start,
        path.end,
      )
    Arc(center, radius, from, to) ->
      RenderPath(
        arc_points(center, radius, from, to),
        path.thickness,
        color,
        path.start,
        path.end,
      )
    // The innermost Colored wins, since it renders its shape last.
    Colored(inner, chosen) -> render_path(Path(..path, shape: inner), chosen)
  }
}

// How many degrees of a curve each straight segment covers.
const degrees_per_segment = 5.0

// Points along a circle from one angle to another (in degrees, clockwise on
// screen), close enough together that the polyline looks smooth. The pen
// follows them in order, so the animation traces the curve.
fn arc_points(
  center: Point,
  radius: Float,
  from: Float,
  to: Float,
) -> List(Point) {
  let span = to -. from
  let segments =
    float.max(1.0, float.ceiling(float.absolute_value(span) /. degrees_per_segment))
    |> float.round
  // Built from the last point back to the first, so prepending keeps order.
  int.range(from: segments, to: -1, with: [], run: fn(points, i) {
    let degrees = from +. span *. int.to_float(i) /. int.to_float(segments)
    let radians = degrees *. pi /. 180.0
    [
      Point(center.x +. radius *. cos(radians), center.y +. radius *. sin(radians)),
      ..points
    ]
  })
}

const pi = 3.141592653589793

@external(javascript, "./geometry_ffi.mjs", "sin")
fn sin(radians: Float) -> Float

@external(javascript, "./geometry_ffi.mjs", "cos")
fn cos(radians: Float) -> Float
