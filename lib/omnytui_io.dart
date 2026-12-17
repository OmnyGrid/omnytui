/// The native terminal driver for omnytui apps: [Terminal] puts the real TTY
/// in raw mode on the alternate screen and reports its size and resizes.
///
/// Import this alongside `package:omnytui/omnytui.dart` in a command-line
/// app; it needs `dart:io`.
library;

export 'src/io/terminal.dart';
