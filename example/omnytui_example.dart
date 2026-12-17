// A minimal omnytui app: a list of items, Enter opens a form to rename the
// selected one, `x` asks before removing it, Ctrl-Q quits.
//
// Run it in a real terminal: dart run example/omnytui_example.dart
import 'dart:async';

import 'package:omnytui/omnytui.dart';
import 'package:omnytui/omnytui_io.dart';

Future<void> main() async {
  final app = ExampleApp(Terminal());
  await app.run();
}

/// The example app: one list screen, a [Form] and a [Confirm] on top.
class ExampleApp {
  ExampleApp(this.terminal);

  final TerminalDriver terminal;
  final items = ['alpha', 'beta', 'gamma'];
  final list = ListState();
  final done = Completer<void>();
  Form? form;
  Confirm? confirm;
  String? message;

  Future<void> run() async {
    terminal.enter();
    final decoder = KeyDecoder();
    late final StreamSubscription<List<int>> sub;

    // Handles [keys] one at a time with input paused, so a key that arrives
    // while a submit is awaited waits its turn.
    Future<void> dispatch(List<KeyEvent> keys) async {
      sub.pause();
      for (final key in keys) {
        if (done.isCompleted) break;
        await handle(key);
      }
      if (!done.isCompleted) {
        render();
        sub.resume();
      }
    }

    // A bare Escape (one ESC byte, nothing after it) cannot be told from the
    // start of an escape sequence until a short timeout passes: the timer
    // then delivers it, so Esc closes forms and answers dialogs.
    final escape = LoneEscapeTimer(decoder, (keys) => dispatch(keys));
    sub = terminal.input.listen((bytes) async {
      escape.cancel();
      await dispatch(decoder.decode(bytes));
      escape.arm();
    });
    final resize = terminal.resizeEvents.listen((_) {
      terminal.invalidate();
      render();
    });
    render();
    try {
      await done.future;
    } finally {
      escape.cancel();
      await sub.cancel();
      await resize.cancel();
      terminal.leave();
    }
  }

  Future<void> handle(KeyEvent key) async {
    if (confirm case final c?) {
      if (await c.handleKey(key)) confirm = null;
      return;
    }
    if (form case final f?) {
      if (await f.handleKey(key)) form = null;
      return;
    }
    message = null;
    if (key.type == KeyType.ctrlChar && key.ctrl == 'q') {
      done.complete();
    } else if (list.handleKey(key, count: items.length)) {
      // moved
    } else if (key.type == KeyType.enter && items.isNotEmpty) {
      final index = list.selected;
      form = Form(
        title: 'Rename',
        fields: [FormField.text('name', value: items[index])],
        onSubmit: (fields) async {
          if (fields.first.value.isEmpty) return false;
          items[index] = fields.first.value;
          message = 'Renamed';
          return true;
        },
      );
    } else if (key.type == KeyType.char &&
        key.text == 'x' &&
        items.isNotEmpty) {
      final index = list.selected;
      confirm = Confirm(
        title: 'Remove ${items[index]}?',
        hint: 'y = remove · n = keep',
        onYes: () async => items.removeAt(index),
      );
    }
  }

  void render() {
    final size = terminal.size;
    final buf = ScreenBuffer(size.cols, size.rows)..clear(Palette.editorBg);
    final full = Rect(0, 0, size.cols, size.rows);
    final (body, status) = full.splitBottom(1);
    final (content, hints) = body.splitBottom(1);
    ListView.render(
      buf,
      content,
      list,
      count: items.length,
      paintRow: (i, row, selected) => drawBar(
        buf,
        row,
        items[i],
        selected ? TuiTheme.monochrome.rowSelected : Palette.editorBg,
      ),
    );
    KeyHints.render(buf, hints, const [
      ('↑↓', 'move'),
      ('Enter', 'rename'),
      ('x', 'remove'),
      ('^Q', 'quit'),
    ]);
    StatusLine.render(buf, status, '${items.length} item(s)', message: message);
    form?.render(buf, full);
    confirm?.render(buf, full);
    terminal.present(buf);
  }
}
