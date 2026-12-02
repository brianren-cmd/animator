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
  type Path, type Point, type Shape, Arc, Circle, Colored, Line, Path, Point,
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
      use r <- result.try(to_radius(radius))
      Ok(Circle(c, r))
    }
    VData("Arc", [center, radius, VInt(from), VInt(to)]) -> {
      use c <- result.try(to_point(center))
      use r <- result.try(to_radius(radius))
      Ok(Arc(c, r, int.to_float(from), int.to_float(to)))
    }
    VData("Arc", _) ->
      Error(BadDrawing("an Arc's start_angle and end_angle must be Ints"))
    VData("Colored", [inner, color]) -> {
      use s <- result.try(to_shape(inner))
      use c <- result.try(to_color(color))
      Ok(Colored(s, c))
    }
    _ -> Error(BadDrawing("a Path's shape must be a recognized shape"))
  }
}

fn to_radius(v: Value) -> Result(Float, EvalError) {
  case v {
    VInt(r) if r >= 0 -> Ok(int.to_float(r))
    VInt(_) -> Error(BadDrawing("a radius can't be negative"))
    _ -> Error(BadDrawing("a radius must be an Int"))
  }
}

// A Color record as a CSS colour, with each channel clamped to [0, 255].
fn to_color(v: Value) -> Result(String, EvalError) {
  case v {
    VData("Color", [VInt(r), VInt(g), VInt(b)]) -> {
      let channel = fn(x) { int.to_string(int.clamp(x, 0, 255)) }
      Ok(
        "rgb(" <> channel(r) <> ", " <> channel(g) <> ", " <> channel(b) <> ")",
      )
    }
    _ -> Error(BadDrawing("Colored's color must be a Color(r, g, b)"))
  }
}

fn to_point(v: Value) -> Result(Point, EvalError) {
  case v {
    VData("Point", [VInt(x), VInt(y)]) ->
      Ok(Point(int.to_float(x), int.to_float(y)))
    _ -> Error(BadDrawing("expected a Point"))
  }
}
