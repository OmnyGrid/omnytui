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
