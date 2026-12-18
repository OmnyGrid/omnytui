# omnytui

[![pub package](https://img.shields.io/pub/v/omnytui.svg?logo=dart&logoColor=00b9fc)](https://pub.dev/packages/omnytui)
[![Null Safety](https://img.shields.io/badge/null-safety-brightgreen)](https://dart.dev/null-safety)
[![Dart CI](https://github.com/OmnyGrid/omnytui/actions/workflows/dart.yml/badge.svg?branch=master)](https://github.com/OmnyGrid/omnytui/actions/workflows/dart.yml)
[![codecov](https://codecov.io/gh/OmnyGrid/omnytui/branch/master/graph/badge.svg)](https://codecov.io/gh/OmnyGrid/omnytui)
[![GitHub Tag](https://img.shields.io/github/v/tag/OmnyGrid/omnytui?logo=git&logoColor=white)](https://github.com/OmnyGrid/omnytui/releases)
[![New Commits](https://img.shields.io/github/commits-since/OmnyGrid/omnytui/latest?logo=git&logoColor=white)](https://github.com/OmnyGrid/omnytui/network)
[![Last Commits](https://img.shields.io/github/last-commit/OmnyGrid/omnytui?logo=git&logoColor=white)](https://github.com/OmnyGrid/omnytui/commits/master)
[![Pull Requests](https://img.shields.io/github/issues-pr/OmnyGrid/omnytui?logo=github&logoColor=white)](https://github.com/OmnyGrid/omnytui/pulls)
[![Code size](https://img.shields.io/github/languages/code-size/OmnyGrid/omnytui?logo=github&logoColor=white)](https://github.com/OmnyGrid/omnytui)
[![License](https://img.shields.io/github/license/OmnyGrid/omnytui?logo=open-source-initiative&logoColor=green)](https://github.com/OmnyGrid/omnytui/blob/master/LICENSE)

A **small, dependency-free toolkit for full-screen terminal UIs** in **pure
Dart**.

omnytui is the rendering and input layer of the
[omnyshell](https://pub.dev/packages/omnyshell) IDE and dashboard and of the
[pub_relay](https://pub.dev/packages/pub_relay) dashboard and configuration
wizard, published on its own. It deliberately has no widget tree and no
layout engine:

- your app owns its state,
- paints a frame into a `ScreenBuffer` whenever something changes,
- and routes each decoded key to whatever has focus.

The driver diffs each frame against the previous one, so only changed cells
reach the terminal.

```text
 terminal bytes ──► KeyDecoder ──► KeyEvent ──► your app's state
                                                       │
 terminal ◄── TerminalDriver.present ◄── ScreenBuffer ◄┘  (paint a frame)
```

The core library does not import `dart:io`, so it **also compiles for the
web**: a browser terminal (such as xterm.js) can be a `TerminalDriver`.

## API Documentation

See the [API Documentation][api_doc] for the full list of classes and APIs.

[api_doc]: https://pub.dev/documentation/omnytui/latest/

## Features

- **Diffed rendering.** `ScreenBuffer` is an off-screen grid of styled cells.
  `renderDiff` emits the minimal ANSI that turns the previous frame into the
  new one: no flicker and few bytes, even over SSH.
- **Styles.** `Style` (bold, italic, underline, reverse, dim) with `Color`s
  from the 16 named ANSI colours or the 256-colour palette.
- **Layout helpers.** `Rect` with `splitTop`, `splitBottom`, `splitLeft`,
  `deflate` and `contains`: enough to carve a screen into bars, panes and
  dialogs.
- **Input decoding.** `KeyDecoder` turns raw bytes into `KeyEvent`s:
  - UTF-8 characters, arrows, Home/End, PgUp/PgDn, Delete
  - Ctrl-letters and Shift-Tab
  - the mouse wheel and left clicks (SGR and legacy encodings)
  - a bare Escape, told apart from the start of an escape sequence by a
    short timeout (`LoneEscapeTimer`)
- **Terminal drivers.**
  - `TerminalDriver` is the interface an app renders to.
  - `AnsiTerminalDriver` is the shared ANSI base: alternate screen, cursor,
    SGR and frame diffing.
  - `Terminal` (in `omnytui_io.dart`) drives a real TTY: raw mode, flow
    control, size and resize events. It can also read from a shared stdin
    broadcast, for apps that hand the terminal to a child process.
- **Widgets.** Each widget is a small class with `handleKey` and `render`:
  - `Form`: text, secret, toggle and choice fields, per-field help,
    validation retry, scrolling, and Home/End to the first field/Submit.
    A text field can suggest a value while empty (shown dimmed; → fills it
    in), computed live from the other fields.
  - `Confirm`: a yes/no dialog (`y`/Enter, `n`/Esc).
  - `Pager`: a full-screen scrollable text view.
  - `ListView` and `ListState`: selection, paging and scrolling.
  - `KeyValueView`: sectioned label/value rows with word wrapping.
  - `TabStrip`, `KeyHints`, `StatusLine` and `InputDialog`.
- **Themes.** `TuiTheme` (default: `TuiTheme.monochrome`) and `Palette` keep
  every colour in one place.
- **Testing helpers.** `package:omnytui/testing.dart` lets an entire app be
  driven in a unit test: `FakeTerminal`, `frameText`, `pump`, `Keys` and
  `pressEscape`.
- **No dependencies.** Only the Dart SDK.

## Architecture

```text
lib/
├── omnytui.dart        # the core and the widgets (no dart:io, web-safe)
├── omnytui_io.dart     # Terminal: the native TTY driver (dart:io)
├── testing.dart        # FakeTerminal and helpers for tests
└── src/
    ├── core/           # ScreenBuffer, Style/Color, Rect, KeyDecoder, drivers
    ├── io/             # Terminal
    └── widgets/        # Form, Confirm, Pager, ListView, KeyValueView, bars, theme
```

## Getting started

```yaml
dependencies:
  omnytui: ^1.1.0
```

```dart
import 'package:omnytui/omnytui.dart';     // core + widgets (works on the web)
import 'package:omnytui/omnytui_io.dart';  // Terminal (command-line apps)
```

## Usage

### The app loop

An omnytui app does four things:

1. enter full-screen mode,
2. decode input,
3. update its state,
4. paint a frame.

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
    ListView.render(
      buf,
      body,
      list,
      count: items.length,
      paintRow: (i, row, selected) => drawBar(
        buf,
        row,
        items[i],
        selected ? TuiTheme.monochrome.rowSelected : Palette.editorBg,
      ),
    );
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
  terminal.leave(); // always restore the terminal
}
```

A real app also listens to `terminal.resizeEvents` (call `invalidate()` and
re-render). It also uses a `LoneEscapeTimer`, so that a bare Escape key is
delivered once no further bytes follow it. See
[`example/omnytui_example.dart`](example/omnytui_example.dart) for the
complete loop, with a form and a confirmation dialog.

### Painting

```dart
final buf = ScreenBuffer(80, 24)..clear(Palette.editorBg);
final screen = Rect(0, 0, 80, 24);
final (header, rest) = screen.splitTop(1);
final (body, status) = rest.splitBottom(1);

drawBar(buf, header, ' My app', const Style(bold: true, bg: Color.indexed(238)));
buf.drawText(
  body.left + 2,
  body.top + 1,
  'Hello',
  const Style(fg: Color.ansi(2, bright: true)),
  maxWidth: body.width - 4,
);
StatusLine.render(buf, status, ' ready', message: 'Saved');
```

`drawText` returns the column after the text, so styled runs can be
chained. Writes outside the buffer are clipped.

### Widgets

Open widgets take every key, so route keys to them first. Each `handleKey`
says whether the widget closed:

```dart
Form? form;
Confirm? confirm;

Future<void> handle(KeyEvent key) async {
  if (confirm case final c?) {
    if (await c.handleKey(key)) confirm = null;
    return;
  }
  if (form case final f?) {
    if (await f.handleKey(key)) form = null;
    return;
  }
  // … the screen's own keys
}

void openRename(String current) {
  form = Form(
    title: 'Rename',
    fields: [
      FormField.text('Name', value: current, key: 'name', help: 'A new name.'),
      FormField.choice('Kind', const ['file', 'folder'], key: 'kind'),
      FormField.toggle('Public', key: 'public'),
      FormField.secret('Token', key: 'token'),
    ],
    onSubmit: (fields) async {
      final name = fields.firstWhere((f) => f.key == 'name').value;
      if (name.isEmpty) return false; // keep the form open
      return true; // close it
    },
  );
}

// In render(), after the screen, over everything:
form?.render(buf, fullScreen);
confirm?.render(buf, fullScreen);
```

- `FormField.text(…, suggest: () => …)` offers a value while the field is
  empty. The callback runs on every render, so it can read other fields (a
  file name that follows a "Name" field, say). The suggestion shows dimmed
  after the caret, → fills it in, and `FormField.suggestion` gives it to a
  submit handler that wants to use it for a blank field.
- `Confirm.answer(key)` returns `true`, `false` or `null`. It is for apps that
  want to close the dialog *before* running its action, for example so that a
  "working…" message renders without it.
- `KeyValueView.render` returns the clamped scroll offset; keep it for the
  next frame.

### Themes

`Form`, `Confirm`, `Pager`, `KeyValueView`, `TabStrip`, `KeyHints` and
`StatusLine` take a `theme:` (`ListView` leaves row styles to your
`paintRow`; `InputDialog` takes explicit styles). `TuiTheme.monochrome` is a
neutral gray look with a light accent. A custom theme changes them all at
once:

```dart
const theme = TuiTheme(accent: Color.indexed(81), rowSelected: Palette.treeSelectedActive);
form.render(buf, full, theme: theme);
```

### Web terminals

`AnsiTerminalDriver` implements the alternate screen, cursor and SGR output
and the frame diffing. To drive a browser terminal, extend it and supply:

- the byte sink (`writeAnsi`),
- `size`,
- the `input` and `resizeEvents` streams.

```dart
class XtermDriver extends AnsiTerminalDriver {
  // writeAnsi → xterm.write; input ← xterm.onData; size ← xterm.cols/rows
}
```

omnyshell's web client renders its IDE this way.

### Handing the terminal to another program

To run an editor or a shell from inside the UI:

1. cancel the input subscription,
2. `leave()` the full screen,
3. run the program,
4. then `enter()`, `invalidate()` and subscribe again.

stdin can only be listened to once, so own a single stdin broadcast and pass
it as `Terminal(inputOverride: stream)`. The program you hand the terminal to
can then read from the same stream.

## Testing

`FakeTerminal` records the last frame and lets a test type into the app:

```dart
import 'package:omnytui/testing.dart';
import 'package:test/test.dart';

test('renames an item', () async {
  final term = FakeTerminal(cols: 80, rows: 24);
  final done = MyApp(terminal: term).run();
  await pump();
  expect(frameText(term.lastFrame), contains('alpha'));

  term.send(Keys.enter);           // open the form
  await pump();
  term.sendKeys('-2');             // type
  term..send(Keys.end)..send(Keys.enter); // Submit
  await pump();
  expect(frameText(term.lastFrame), contains('alpha-2'));

  term.send(Keys.ctrl('q'));
  await done;
});
```

`pressEscape(term)` sends a bare Escape and waits for the decoder's timeout.

## Used by

- [omnyshell](https://pub.dev/packages/omnyshell): its IDE (`omnyshell ide`,
  `:ide`) and `omnyshell dashboard`.
- [pub_relay](https://pub.dev/packages/pub_relay): `pub_relay dashboard` and
  `pub_relay config wizard`.

## Running the example and tests

```sh
dart pub get
dart analyze
dart test                     # VM
dart test --platform chrome   # the core on the web
dart run example/omnytui_example.dart   # in a real terminal
```

# Author

Graciliano M. Passos: [gmpassos@GitHub][github].

[github]: https://github.com/gmpassos

## License

[Apache License - Version 2.0][apache_license]

[apache_license]: https://www.apache.org/licenses/LICENSE-2.0.txt
