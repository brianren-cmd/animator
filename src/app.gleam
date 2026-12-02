//// Animator -- an application for program-generated drawings.

import builtins
import data
import drawing
import editor
import errors
import gleam/float
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import lustre
import lustre/attribute as attr
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/event
import parser
import render
import shape.{type Path}

/// Your app's public address, once you've deployed it in Problem 13, such as
/// "https://your-username.github.io/animator/".
pub const public_url = "https://brianren-cmd.github.io/animator/"

/// Set to True if you would like your app's URL included in the course gallery.
pub const include_app_in_gallery = False

/// A link to your video from Problem 14, which anyone with the link can watch.
pub const video_url = "https://drive.google.com/file/d/1m8Aa_K8G33nif_0v-PJMwlF0rS2NfWTg/view"

/// Set to True if you would like your video included in the course gallery.
pub const include_video_in_gallery = False

// The colours paths are drawn in, cycling through the list in order.
const palette = [
  "#ff6b6b", "#ffd93d", "#6bcb77", "#4d96ff", "#c77dff", "#ff9f45", "#2ec4b6",
  "#f15bb5",
]

// The drawing menu's option value that asks to create a new drawing.
const new_drawing_value = "__new_drawing__"

// ── Model ──────────────────────────────────────────────────────────────────────

pub type Model {
  Model(
    // The code in the editor.
    source: String,
    // Whether the code editor is shown.
    code_open: Bool,
    // The error from the latest run of the code, if it failed.
    error: Result(Nil, String),
    // The value passed to draw.
    shape_slider: Int,
    // The speed slider's value, a multiple of normal speed.
    speed: Float,
    // Whether the pause button is holding the animation still.
    paused: Bool,
    // The saved drawings and which one is open.
    library: data.Library,
  )
}

pub type Msg {
  SetCode(String)
  SetShapeSlider(String)
  SetSpeed(String)
  TogglePause
  ResetClock
  // A choice from the drawing menu: a drawing's name, or new_drawing_value.
  ChooseDrawing(String)
  // The name typed for a new drawing ("" if cancelled).
  NewDrawingNamed(String)

  // Layout controls
  ToggleCode
}

// ── Init ───────────────────────────────────────────────────────────────────────

pub fn init(_flags: Nil) -> #(Model, Effect(Msg)) {
  // Restore the saved library (or start with the examples), reopening the
  // drawing that was open last.
  let library = data.load()
  let source = data.current_source(library)
  #(
    Model(
      source: source,
      code_open: True,
      error: Ok(Nil),
      shape_slider: 50,
      speed: 1.0,
      paused: False,
      library: library,
    ),
    // Effects that happen automatically at the start go here.
    effect.batch([
      editor.mount(source, SetCode),
      effect.from(fn(dispatch) { dispatch(SetCode(source)) }),
    ]),
  )
}

// Parse and evaluate a draw function at the given shape-slider value, returning
// the rendered paths on success, or a human-readable message on failure.
fn run_source(shape_slider: Int, source: String) -> Result(List(Path), String) {
  case parser.parse_program(source, builtins.global_frame()) {
    Error(msg) -> Error(msg)
    Ok(program) ->
      drawing.try_draw(shape_slider, program)
      // Convert Error(EvalError) to Error(String) with a useful error message.
      |> result.map_error(errors.error_message)
  }
}

// Run the model's code and hand the result to the canvas: its paths when it
// works, or nothing when it fails, with the error kept in the model to show.
fn redraw(model: Model) -> #(Model, Effect(Msg)) {
  case run_source(model.shape_slider, model.source) {
    Ok(paths) -> #(Model(..model, error: Ok(Nil)), animate(paths))
    Error(msg) -> #(Model(..model, error: Error(msg)), animate([]))
  }
}

fn animate(paths: List(Path)) -> Effect(Msg) {
  let render_paths =
    list.index_map(paths, fn(path, i) { render.render_path(path, color(i)) })
  effect.from(fn(_) { render.set_drawing(render_paths) })
}

fn color(i: Int) -> String {
  case list.drop(palette, i % list.length(palette)) {
    [c, ..] -> c
    [] -> "#ffffff"
  }
}

// Tell the canvas its speed: the slider's, unless paused.
fn speed_effect(model: Model) -> Effect(Msg) {
  let rate = case model.paused {
    True -> 0.0
    False -> model.speed
  }
  effect.from(fn(_) { render.set_speed(rate) })
}

fn reset_effect() -> Effect(Msg) {
  effect.from(fn(_) { render.reset_clock() })
}

// Open the library's current drawing: save the choice, show its code in the
// editor, and animate it from the start.
fn open_current(model: Model, library: data.Library) -> #(Model, Effect(Msg)) {
  data.save(library)
  let source = data.current_source(library)
  let #(model, draw) = redraw(Model(..model, library: library, source: source))
  #(model, effect.batch([editor.mount(source, SetCode), reset_effect(), draw]))
}

// Range inputs report "1" as well as "1.5", and float.parse only accepts the
// second form.
fn parse_number(text: String) -> Result(Float, Nil) {
  case float.parse(text) {
    Ok(x) -> Ok(x)
    Error(Nil) -> int.parse(text) |> result.map(int.to_float)
  }
}

// ── Update ─────────────────────────────────────────────────────────────────────

pub fn update(model: Model, msg: Msg) -> #(Model, Effect(Msg)) {
  case msg {
    ToggleCode -> #(Model(..model, code_open: !model.code_open), effect.none())

    // After each keystroke in the editor, save the code, evaluate it, and
    // animate the result (or report its error). The clock keeps running.
    SetCode(text) -> {
      let library = data.set_current_source(model.library, text)
      data.save(library)
      redraw(Model(..model, source: text, library: library))
    }

    SetShapeSlider(text) ->
      case int.parse(text) {
        Ok(n) -> redraw(Model(..model, shape_slider: n))
        Error(Nil) -> #(model, effect.none())
      }

    SetSpeed(text) ->
      case parse_number(text) {
        Ok(rate) -> {
          let model = Model(..model, speed: rate)
          #(model, speed_effect(model))
        }
        Error(Nil) -> #(model, effect.none())
      }

    TogglePause -> {
      let model = Model(..model, paused: !model.paused)
      #(model, speed_effect(model))
    }

    ResetClock -> #(model, reset_effect())

    ChooseDrawing(choice) ->
      case choice == new_drawing_value {
        True -> #(
          model,
          effect.from(fn(dispatch) {
            dispatch(NewDrawingNamed(data.prompt_drawing_name()))
          }),
        )
        False -> open_current(model, data.select(model.library, choice))
      }

    NewDrawingNamed(name) ->
      case string.trim(name) {
        // Cancelled: keep the open drawing. The menu snaps back to it, since
        // its value comes from the model.
        "" -> #(model, effect.none())
        name -> open_current(model, data.add(model.library, name))
      }
  }
}

// ── View ──────────────────────────────────────────────────────────────────
//
// Two side-by-side panes: the code editor on the left and its animation on the
// right. The code column can be hidden to expand the right pane.

pub fn view(model: Model) -> Element(Msg) {
  let app_class = case model.code_open {
    True -> "app"
    False -> "app code-hidden"
  }
  // The code column still exists even when hidden (CSS collapses it) so the
  // mounted CodeMirror editor keeps its state across show/hide.
  html.div([attr.class(app_class)], [
    html.div([attr.class("code-col")], [
      editor.view_panel(ToggleCode),
    ]),
    view_anim(model),
  ])
}

// The right pane: controls on top, the canvas, and any error below it.
fn view_anim(model: Model) -> Element(Msg) {
  html.div([attr.class("canvas-area")], [
    view_toolbar(model),
    html.div([attr.class("stage")], [
      html.canvas([attr.id("animation-canvas"), attr.class("canvas")]),
    ]),
    view_error(model),
  ])
}

fn view_error(model: Model) -> Element(Msg) {
  case model.error {
    Ok(Nil) -> element.none()
    Error(msg) ->
      html.pre([attr.class("error"), attr.role("alert")], [html.text(msg)])
  }
}

fn view_toolbar(model: Model) -> Element(Msg) {
  html.div([attr.class("toolbar")], [
    view_reveal_code(model),
    view_drawing_select(model),
    html.button(
      [
        attr.class("icon-btn"),
        attr.attribute("title", case model.paused {
          True -> "Play"
          False -> "Pause"
        }),
        event.on_click(TogglePause),
      ],
      [
        html.text(case model.paused {
          True -> "▶"
          False -> "⏸"
        }),
      ],
    ),
    html.button(
      [
        attr.class("icon-btn"),
        attr.attribute("title", "Restart the animation"),
        event.on_click(ResetClock),
      ],
      [html.text("⟲")],
    ),
    slider(
      label: "shape",
      test_id: "shape-slider",
      min: "0",
      max: "100",
      step: "1",
      value: int.to_string(model.shape_slider),
      shown: int.to_string(model.shape_slider),
      on_input: SetShapeSlider,
    ),
    slider(
      label: "speed",
      test_id: "speed-slider",
      min: "-4",
      max: "4",
      step: "0.25",
      value: float.to_string(model.speed),
      shown: float.to_string(model.speed) <> "×",
      on_input: SetSpeed,
    ),
  ])
}

// The drawing menu: every saved drawing, then an option to create a new one.
fn view_drawing_select(model: Model) -> Element(Msg) {
  let options =
    list.map(model.library.drawings, fn(d) {
      html.option(
        [attr.value(d.0), attr.selected(d.0 == model.library.current)],
        d.0,
      )
    })
  html.select(
    [
      attr.class("drawing-select"),
      attr.attribute("data-test-id", "drawing-select"),
      attr.attribute("title", "Choose a drawing"),
      attr.value(model.library.current),
      event.on_change(ChooseDrawing),
    ],
    list.append(options, [
      html.option([attr.value(new_drawing_value)], "+ New drawing…"),
    ]),
  )
}

fn slider(
  label label: String,
  test_id test_id: String,
  min min: String,
  max max: String,
  step step: String,
  value value: String,
  shown shown: String,
  on_input on_input: fn(String) -> Msg,
) -> Element(Msg) {
  html.label([attr.class("slider")], [
    html.span([attr.class("slider-label")], [html.text(label)]),
    html.input([
      attr.type_("range"),
      attr.attribute("data-test-id", test_id),
      attr.min(min),
      attr.max(max),
      attr.step(step),
      attr.value(value),
      event.on_input(on_input),
    ]),
    html.span([attr.class("slider-value")], [html.text(shown)]),
  ])
}

// The button that brings the code column back, at the start of the toolbar.
// Nothing is rendered while the column is already showing (its own header holds
// the button that hides it).
fn view_reveal_code(model: Model) -> Element(Msg) {
  case model.code_open {
    True -> element.none()
    False ->
      html.button(
        [
          attr.class("icon-btn"),
          attr.attribute("title", "Show code"),
          event.on_click(ToggleCode),
        ],
        [html.text("⟩")],
      )
  }
}

// ── Main ───────────────────────────────────────────────────────────────────────

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)
  Nil
}
