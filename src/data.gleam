//// The library of saved drawings. A drawing is a name and the source of its draw
//// function.

import examples
import gleam/dynamic/decode
import gleam/json
import gleam/list

// ── localStorage (data_ffi.mjs) ───────────────────────────────────────────────

/// The string stored in localStorage under key, or an Error if there isn't one.
@external(javascript, "./data_ffi.mjs", "storageGet")
pub fn storage_get(key: String) -> Result(String, Nil)

/// Store value in localStorage under key, replacing anything already there. If that
/// isn't possible, this logs the reason to the browser console.
@external(javascript, "./data_ffi.mjs", "storageSet")
pub fn storage_set(key: String, value: String) -> Nil

// ── The new-drawing prompt (data_ffi.mjs) ─────────────────────────────────────

/// Prompt the user to name a new drawing; "" (empty string) means they
/// cancelled or left it blank.
@external(javascript, "./data_ffi.mjs", "promptDrawingName")
pub fn prompt_drawing_name() -> String

// ── The library ───────────────────────────────────────────────────────────────

/// Every saved drawing, as #(name, source) pairs in menu order, and the name of
/// the one that is open in the editor.
pub type Library {
  Library(drawings: List(#(String, String)), current: String)
}

/// The single localStorage key that holds the whole library, as JSON.
const storage_key = "animator-library"

/// The code a newly created drawing starts with.
pub const new_drawing_source =
  "fn draw(shape_slider: Int) -> List(Path) {
  []
}
"

/// The library that a browser with nothing saved starts with: the examples, with
/// the first one open.
pub fn default_library() -> Library {
  let current = case examples.all {
    [#(name, _), ..] -> name
    [] -> ""
  }
  Library(drawings: examples.all, current: current)
}

/// Restore the library from localStorage, or start with the examples if nothing
/// usable is saved there.
pub fn load() -> Library {
  case storage_get(storage_key) {
    Error(Nil) -> default_library()
    Ok(text) ->
      case json.parse(text, library_decoder()) {
        Ok(Library(drawings: [], ..)) | Error(_) -> default_library()
        Ok(library) -> library |> add_missing_examples |> ensure_current
      }
  }
}

// Append any example whose name the saved library doesn't have yet, so examples
// added in a later version of the app still reach the menu. Saved drawings,
// including edited examples, are kept exactly as they are.
fn add_missing_examples(library: Library) -> Library {
  let missing =
    list.filter(examples.all, fn(example) {
      list.key_find(library.drawings, example.0) == Error(Nil)
    })
  Library(..library, drawings: list.append(library.drawings, missing))
}

/// Write the whole library to localStorage.
pub fn save(library: Library) -> Nil {
  storage_set(storage_key, json.to_string(encode(library)))
}

/// The source of the open drawing.
pub fn current_source(library: Library) -> String {
  source_of(library, library.current)
}

/// The source of the drawing called name, or "" if there isn't one.
pub fn source_of(library: Library, name: String) -> String {
  case list.key_find(library.drawings, name) {
    Ok(source) -> source
    Error(Nil) -> ""
  }
}

/// Replace the open drawing's source.
pub fn set_current_source(library: Library, source: String) -> Library {
  Library(
    ..library,
    drawings: list.key_set(library.drawings, library.current, source),
  )
}

/// Open the drawing called name, if there is one.
pub fn select(library: Library, name: String) -> Library {
  case list.key_find(library.drawings, name) {
    Ok(_) -> Library(..library, current: name)
    Error(Nil) -> library
  }
}

/// Add a new drawing called name to the end of the menu and open it. If a
/// drawing already has that name, just open that one instead.
pub fn add(library: Library, name: String) -> Library {
  case list.key_find(library.drawings, name) {
    Ok(_) -> Library(..library, current: name)
    Error(Nil) ->
      Library(
        drawings: list.append(library.drawings, [#(name, new_drawing_source)]),
        current: name,
      )
  }
}

// If the saved current drawing no longer exists, open the first one.
fn ensure_current(library: Library) -> Library {
  case list.key_find(library.drawings, library.current), library.drawings {
    Ok(_), _ -> library
    Error(Nil), [#(first, _), ..] -> Library(..library, current: first)
    Error(Nil), [] -> library
  }
}

fn encode(library: Library) -> json.Json {
  json.object([
    #("current", json.string(library.current)),
    #(
      "drawings",
      json.array(library.drawings, fn(d) {
        json.object([#("name", json.string(d.0)), #("source", json.string(d.1))])
      }),
    ),
  ])
}

fn library_decoder() -> decode.Decoder(Library) {
  let drawing = {
    use name <- decode.field("name", decode.string)
    use source <- decode.field("source", decode.string)
    decode.success(#(name, source))
  }
  use current <- decode.field("current", decode.string)
  use drawings <- decode.field("drawings", decode.list(drawing))
  decode.success(Library(drawings: drawings, current: current))
}
