/// omnytui: a small, dependency-free toolkit for full-screen terminal UIs.
///
/// - **Core**: [ScreenBuffer] (an off-screen cell grid with diffed ANSI
///   output), [Style]/[Color], [Rect], [KeyDecoder] (raw bytes to
///   [KeyEvent]s, including mouse wheel and clicks), and the
///   [TerminalDriver] interface with its ANSI base [AnsiTerminalDriver].
/// - **Widgets**: [Form], [Pager], [Confirm], [ListView], [KeyValueView],
///   [TabStrip], [KeyHints], [StatusLine], [InputDialog], themed by
///   [TuiTheme] and [Palette].
///
/// This library does not import `dart:io`, so it also compiles for the web
/// (a browser terminal widget can implement [TerminalDriver]). The native
/// terminal driver is in `package:omnytui/omnytui_io.dart`.
library;

export 'src/core/ansi_terminal_driver.dart';
export 'src/core/geometry.dart';
export 'src/core/key.dart';
export 'src/core/key_decoder.dart';
export 'src/core/screen_buffer.dart';
export 'src/core/style.dart';
export 'src/core/terminal_driver.dart';
export 'src/widgets/bars.dart';
export 'src/widgets/confirm.dart';
export 'src/widgets/form.dart';
export 'src/widgets/input_dialog.dart';
export 'src/widgets/key_value_view.dart';
export 'src/widgets/list_view.dart';
export 'src/widgets/pager.dart';
export 'src/widgets/palette.dart';
export 'src/widgets/theme.dart';
