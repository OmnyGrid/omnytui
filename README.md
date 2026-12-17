# omnytui

[![pub package](https://img.shields.io/pub/v/omnytui.svg)](https://pub.dev/packages/omnytui)
[![Dart CI](https://github.com/OmnyGrid/omnytui/actions/workflows/dart.yml/badge.svg)](https://github.com/OmnyGrid/omnytui/actions/workflows/dart.yml)
[![codecov](https://codecov.io/gh/OmnyGrid/omnytui/graph/badge.svg)](https://codecov.io/gh/OmnyGrid/omnytui)
[![License](https://img.shields.io/github/license/OmnyGrid/omnytui)](https://github.com/OmnyGrid/omnytui/blob/master/LICENSE)

A small, dependency-free toolkit for full-screen terminal UIs in Dart.

omnytui powers the [omnyshell](https://pub.dev/packages/omnyshell) IDE and
dashboard and the [pub_relay](https://pub.dev/packages/pub_relay) dashboard.
It is the rendering and input layer from those apps, kept small and testable:
no widget tree, no layout engine. An app owns its state, paints a frame into a
`ScreenBuffer` on each change, and routes decoded keys to whatever has focus.

## Features

- **`ScreenBuffer`.** An off-screen grid of styled cells. `renderDiff` emits
  only the ANSI needed to turn the previous frame into the new one, so there
  is no flicker and little output.
- **`Style` and `Color`.** 16-colour, 256-colour and truecolour, plus bold,
  italic, underline and inverse.
- **`KeyDecoder`.** Turns raw input bytes into `KeyEvent`s: characters (UTF-8),
  arrows, Home/End, PgUp/PgDn, Ctrl-letters, Shift-Tab, a bare Escape (via a
  short timeout, `LoneEscapeTimer`), and the mouse wheel and clicks (SGR and
  legacy encodings).
- **`TerminalDriver`.** The interface an app renders to. `Terminal`, in
  `omnytui_io.dart`, drives a real TTY: the alternate screen, raw mode, the
  size and resize events. `AnsiTerminalDriver` is the shared ANSI base, so a
  browser terminal widget can be a driver too.
- **Widgets.** Each widget is a small class with `handleKey` and `render`:
  - `Form`: text, secret, toggle and choice fields, with validation retry,
    scrolling and per-field help.
  - `Pager`: a scrollable text view.
  - `Confirm`: a yes/no dialog.
  - `ListView` and `ListState`: selection and scrolling.
  - `KeyValueView`: sectioned label/value rows with wrapping.
  - `TabStrip`, `KeyHints`, `StatusLine` and `InputDialog`.
- **Themes.** `TuiTheme` (default `TuiTheme.monochrome`) and `Palette` set
  the colours in one place.
- **The core works on the web.** `package:omnytui/omnytui.dart` does not
  import `dart:io`.
- **Testing helpers.** `package:omnytui/testing.dart` has `FakeTerminal`,
  `frameText`, `pump`, `Keys` and `pressEscape`, so a whole app can be driven
  and asserted on in a unit test.

## Usage

```dart
import 'package:omnytui/omnytui.dart';
import 'package:omnytui/omnytui_io.dart';

Future<void> main() async {
  final terminal = Terminal()..enter();
  final decoder = KeyDecoder();
  final list = ListState();
  final items = ['alpha', 'beta', 'gamma'];

  void render() {
    final size = terminal.size;
    final buf = ScreenBuffer(size.cols, size.rows)..clear(Palette.editorBg);
    final (body, hints) = Rect(0, 0, size.cols, size.rows).splitBottom(1);
    ListView.render(buf, body, list, count: items.length,
        paintRow: (i, row, selected) => drawBar(buf, row, items[i],
            selected ? TuiTheme.monochrome.rowSelected : Palette.editorBg));
    KeyHints.render(buf, hints, const [('↑↓', 'move'), ('q', 'quit')]);
    terminal.present(buf);
  }

  render();
  await for (final bytes in terminal.input) {
    final keys = decoder.decode(bytes);
    if (keys.any((k) => k.type == KeyType.char && k.text == 'q')) break;
    for (final key in keys) {
      list.handleKey(key, count: items.length);
    }
    render();
  }
  terminal.leave();
}
```

`example/omnytui_example.dart` is a complete small app with a form and a
confirmation dialog.

## Testing an app

```dart
import 'package:omnytui/testing.dart';

final term = FakeTerminal(cols: 80, rows: 24);
final done = MyApp(terminal: term).run();
await pump();
expect(frameText(term.lastFrame), contains('alpha'));
term.send(Keys.down);
await pump();
```

## License

Apache-2.0. See [LICENSE](LICENSE).
