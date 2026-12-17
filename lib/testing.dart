/// Test helpers for apps built on omnytui: a scriptable [FakeTerminal], a
/// frame-to-text dump ([frameText]) and key-sending helpers.
///
/// ```dart
/// final term = FakeTerminal();
/// final run = MyApp(terminal: term).run();
/// await pump();
/// expect(frameText(term.lastFrame), contains('Ready'));
/// term.sendKeys('q');
/// ```
library;

import 'dart:async';
import 'dart:convert';

import 'omnytui.dart';

/// A scriptable [TerminalDriver] backed by a broadcast input stream, so an app
/// can cancel and re-listen to it around a terminal handoff exactly as it does
/// with a shared stdin broadcast. It records the last presented frame.
class FakeTerminal implements TerminalDriver {
  FakeTerminal({this.cols = 100, this.rows = 30});

  /// The reported width.
  int cols;

  /// The reported height.
  int rows;

  final _input = StreamController<List<int>>.broadcast();
  final _resize = StreamController<void>.broadcast();

  /// The last frame passed to [present], or `null` before the first.
  ScreenBuffer? lastFrame;

  /// Whether the app is in full-screen mode ([enter] without [leave]).
  bool entered = false;

  /// How many times the app entered full-screen mode.
  int enterCount = 0;

  /// Sends raw [bytes] as terminal input.
  void send(List<int> bytes) => _input.add(bytes);

  /// Sends [text] as typed characters.
  void sendKeys(String text) => _input.add(utf8.encode(text));

  /// Changes the size and fires a resize event.
  void resize(int newCols, int newRows) {
    cols = newCols;
    rows = newRows;
    _resize.add(null);
  }

  /// Ends the input stream (like stdin closing).
  Future<void> closeInput() => _input.close();

  @override
  ({int cols, int rows}) get size => (cols: cols, rows: rows);

  @override
  void enter({bool mouseWheel = false}) {
    entered = true;
    enterCount++;
  }

  @override
  void leave() => entered = false;

  @override
  void invalidate() {}

  @override
  void present(ScreenBuffer frame, {int? cursorX, int? cursorY}) =>
      lastFrame = frame;

  @override
  Stream<List<int>> get input => _input.stream;

  @override
  Stream<void> get resizeEvents => _resize.stream;
}

/// The characters of [frame], one line per row (`''` for `null`), so tests
/// can assert on what is shown with `contains`.
String frameText(ScreenBuffer? frame) {
  if (frame == null) return '';
  final rows = <String>[];
  for (var y = 0; y < frame.height; y++) {
    final sb = StringBuffer();
    for (var x = 0; x < frame.width; x++) {
      sb.write(frame.cellAt(x, y).char);
    }
    rows.add(sb.toString());
  }
  return rows.join('\n');
}

/// Lets pending microtasks and zero-delay timers run [times] times, so input
/// sent to a [FakeTerminal] is handled and the frame re-rendered.
Future<void> pump([int times = 8]) async {
  for (var i = 0; i < times; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Byte sequences for keys that are not plain characters.
abstract final class Keys {
  static const enter = [13];
  static const tab = [9];
  static const backTab = [27, 91, 90];
  static const backspace = [127];
  static const up = [27, 91, 65];
  static const down = [27, 91, 66];
  static const right = [27, 91, 67];
  static const left = [27, 91, 68];
  static const home = [27, 91, 72];
  static const end = [27, 91, 70];
  static const pageUp = [27, 91, 53, 126];
  static const pageDown = [27, 91, 54, 126];

  /// Ctrl plus [letter] (`a`–`z`). As on a real terminal, a few are the same
  /// byte as another key and decode as that key: Ctrl-H as Backspace,
  /// Ctrl-I as Tab, Ctrl-J and Ctrl-M as Enter.
  static List<int> ctrl(String letter) => [
    letter.toLowerCase().codeUnitAt(0) - 96,
  ];
}

/// Presses a bare Escape the way a real terminal sends it (a lone ESC byte),
/// and waits for the decoder to time it out into [KeyType.escape].
///
/// The app must arm a [LoneEscapeTimer] after handling each input chunk (as
/// `example/omnytui_example.dart` does); without one the ESC byte stays in
/// the decoder and is never delivered.
Future<void> pressEscape(FakeTerminal term) async {
  term.send(const [27]);
  await Future<void>.delayed(KeyDecoder.escapeTimeout * 2);
  await pump();
}
