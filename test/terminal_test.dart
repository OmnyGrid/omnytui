@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:omnytui/omnytui.dart';
import 'package:omnytui/omnytui_io.dart';
import 'package:test/test.dart';

/// A stdout that records what is written and reports a chosen size.
class FakeStdout implements Stdout {
  FakeStdout({this.columns = 100, this.lines = 30, this.terminal = true});

  int columns;
  int lines;
  bool terminal;
  bool throwOnSize = false;
  final written = StringBuffer();

  @override
  bool get hasTerminal => terminal;

  @override
  int get terminalColumns {
    if (throwOnSize) throw const StdoutException('no size');
    return columns;
  }

  @override
  int get terminalLines => lines;

  @override
  void write(Object? object) => written.write(object);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A stdin with recordable echo/line modes and a scripted byte stream.
class FakeStdin extends Stream<List<int>> implements Stdin {
  final _bytes = StreamController<List<int>>.broadcast();
  bool _echo = true;
  bool _line = true;
  bool rejectModes = false;
  final modes = <String>[];

  void send(List<int> data) => _bytes.add(data);

  @override
  bool get echoMode {
    if (rejectModes) throw const StdinException('not a terminal');
    return _echo;
  }

  @override
  set echoMode(bool value) {
    if (rejectModes) throw const StdinException('not a terminal');
    _echo = value;
    modes.add('echo=$value');
  }

  @override
  bool get lineMode => _line;

  @override
  set lineMode(bool value) {
    if (rejectModes) throw const StdinException('not a terminal');
    _line = value;
    modes.add('line=$value');
  }

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _bytes.stream.listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('enter/leave switch raw mode and the screen, once each', () {
    final input = FakeStdin();
    final output = FakeStdout();
    final terminal = Terminal(stdin: input, stdout: output)
      ..enter()
      ..enter(); // idempotent
    expect(input.modes, ['echo=false', 'line=false']);
    expect(output.written.toString(), contains('\x1b[?1049h'));
    terminal
      ..present(ScreenBuffer(4, 1)..drawText(0, 0, 'ok', Style.none))
      ..leave()
      ..leave(); // idempotent
    expect(input.modes, ['echo=false', 'line=false', 'echo=true', 'line=true']);
    expect(output.written.toString(), contains('ok'));
    expect(output.written.toString(), contains('\x1b[?1049l'));
  });

  test('a stdin that is not a terminal is left as it is', () {
    final input = FakeStdin()..rejectModes = true;
    final terminal = Terminal(stdin: input, stdout: FakeStdout())
      ..enter()
      ..leave();
    expect(input.modes, isEmpty);
    expect(terminal.size, (cols: 100, rows: 30));
  });

  test('size falls back to 80x24', () {
    final output = FakeStdout(columns: 0, lines: 0);
    expect(Terminal(stdin: FakeStdin(), stdout: output).size, (
      cols: 80,
      rows: 24,
    ));
    output.terminal = false;
    expect(Terminal(stdin: FakeStdin(), stdout: output).size, (
      cols: 80,
      rows: 24,
    ));
    final throwing = FakeStdout()..throwOnSize = true;
    expect(Terminal(stdin: FakeStdin(), stdout: throwing).size, (
      cols: 80,
      rows: 24,
    ));
  });

  test('input comes from stdin, or the override', () async {
    final input = FakeStdin();
    final direct = <List<int>>[];
    final sub = Terminal(
      stdin: input,
      stdout: FakeStdout(),
    ).input.listen(direct.add);
    input.send(const [97]);
    await Future<void>.delayed(Duration.zero);
    expect(direct, [
      [97],
    ]);
    await sub.cancel();

    final override = StreamController<List<int>>.broadcast();
    final terminal = Terminal(
      stdin: input,
      stdout: FakeStdout(),
      inputOverride: override.stream,
    );
    // A controller's streams compare equal (each access is a new object).
    expect(terminal.input, override.stream);
    await override.close();
  });

  test('resize events are a stream', () async {
    final terminal = Terminal(stdin: FakeStdin(), stdout: FakeStdout());
    final sub = terminal.resizeEvents.listen((_) {});
    await sub.cancel();
  });

  test('the defaults are the process stdin and stdout', () {
    expect(identical(defaultStdin, stdin), isTrue);
    expect(identical(defaultStdout, stdout), isTrue);
  });
}
