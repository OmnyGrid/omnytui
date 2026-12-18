## 1.1.0

- **Suggested values in text fields.** `FormField.text` takes a `suggest`
  callback. While the field is empty, its value shows dimmed after the
  caret, and → fills it in. The help row then starts with "→ accepts the
  suggestion". The callback runs on every render, so the suggestion can
  follow other fields. `FormField.suggestion` and
  `FormField.acceptSuggestion()` expose it to callers, and `Form.fieldRow`
  takes a `suggestion` to draw.
- `TuiTheme.suggestion` and `TuiTheme.suggestionFocused`: the colours of a
  suggestion (shown in italics), darker than typed text so it does not
  pass for a value where italics do not render.

## 1.0.0

- First release, extracted from omnyshell's terminal UI:
  - Core: `ScreenBuffer` with diffed ANSI output, `Style`/`Color`, `Rect`,
    `KeyDecoder` (keys, a bare Escape, mouse wheel and clicks),
    `TerminalDriver` and `AnsiTerminalDriver`.
  - `omnytui_io.dart`: `Terminal`, the native TTY driver.
  - Widgets: `Form`, `Pager`, `Confirm`, `ListView`/`ListState`,
    `KeyValueView`, `TabStrip`, `KeyHints`, `StatusLine`, `InputDialog`,
    themed by `TuiTheme` and `Palette`.
  - `testing.dart`: `FakeTerminal`, `frameText`, `pump`, `Keys`,
    `pressEscape`.
