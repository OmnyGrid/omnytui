import 'dart:async';

import 'package:omnytui/omnytui.dart';
import 'package:omnytui/testing.dart';
import 'package:test/test.dart';

/// A driver that records its output, using the base no-op hooks.
class RecordingDriver extends AnsiTerminalDriver {
  final out = StringBuffer();

  @override
  void writeAnsi(String ansi) => out.write(ansi);

  @override
  ({int cols, int rows}) get size => (cols: 10, rows: 2);

  @override
  Stream<List<int>> get input => const Stream.empty();

  @override
  Stream<void> get resizeEvents => const Stream.empty();
}

void main() {
  group('KeyEvent', () {
    test('factories, predicates, equality and toString', () {
      final wheel = KeyEvent.wheel(up: true, x: 1, y: 2);
      final down = KeyEvent.wheel(up: false, x: 1, y: 2);
      final click = KeyEvent.click(x: 3, y: 4);
      final a = KeyEvent.char(0x61);
      final ctrl = KeyEvent.ctrl('q');
      const enter = KeyEvent(KeyType.enter);

      expect(wheel.type, KeyType.wheelUp);
      expect(down.type, KeyType.wheelDown);
      expect(wheel.isWheel && wheel.isMouse, isTrue);
      expect(click.isMouse && !click.isWheel, isTrue);
      expect(a.isMouse, isFalse);
      expect(a.text, 'a');
      expect(ctrl.text, '');
      expect(ctrl.isCtrl('q') && !ctrl.isCtrl('s') && !a.isCtrl('q'), isTrue);

      expect(KeyEvent.char(0x61), a);
      expect(KeyEvent.char(0x61).hashCode, a.hashCode);
      expect(KeyEvent.wheel(up: true, x: 1, y: 2), wheel);
      expect(a == ctrl, isFalse);
      expect(a == Object(), isFalse);

      expect('$a', 'KeyEvent.char(a)');
      expect('${const KeyEvent(KeyType.char)}', 'KeyEvent.char(null)');
      expect('$ctrl', 'KeyEvent.ctrl(q)');
      expect('$wheel', 'KeyEvent.${KeyType.wheelUp}(1, 2)');
      expect('$down', 'KeyEvent.${KeyType.wheelDown}(1, 2)');
      expect('$click', 'KeyEvent.${KeyType.click}(3, 4)');
      expect('$enter', 'KeyEvent.${KeyType.enter}');
    });
  });

  group('KeyDecoder edge cases', () {
    test('invalid and malformed UTF-8, partial sequences, ESC + other', () {
      final d = KeyDecoder();
      // An invalid lead byte, and a lead whose continuation is not one.
      expect(d.decode(const [0xff]).single.type, KeyType.unknown);
      expect(d.decode(const [0xc3, 0x41]).first.type, KeyType.unknown);
      // A 3- and a 4-byte character split across chunks.
      expect(d.decode(const [0xe2, 0x82]), isEmpty);
      expect(d.decode(const [0xac]).single.text, '€');
      expect(d.decode(const [0xf0, 0x9f, 0x98]), isEmpty);
      expect(d.decode(const [0x80]).single.rune, 0x1f600);
      // ESC followed by a byte that starts no sequence: Escape, then it.
      final keys = d.decode(const [27, 0x01]);
      expect(keys.first.type, KeyType.escape);
    });
  });

  group('values', () {
    test('Rect equality, hash and toString', () {
      const r = Rect(1, 2, 3, 4);
      expect(r, const Rect(1, 2, 3, 4));
      expect(r.hashCode, const Rect(1, 2, 3, 4).hashCode);
      expect(r == const Rect(1, 2, 3, 5), isFalse);
      expect('$r', 'Rect(1,2,3,4)');
    });

    test('Cell, Color and Style equality and hash', () {
      const cell = Cell('x', Style.none);
      expect(cell, const Cell('x', Style.none));
      expect(cell.hashCode, const Cell('x', Style.none).hashCode);
      expect(cell == Cell.blank, isFalse);

      expect(Color.red, const Color.ansi(1));
      expect(Color.red.hashCode, const Color.ansi(1).hashCode);
      expect(Color.red.isIndexed, isFalse);
      expect(const Color.indexed(1).isIndexed, isTrue);
      expect(Color.red == const Color.indexed(1), isFalse);

      const style = Style(fg: Color.red, bold: true, dim: true);
      expect(style, const Style(fg: Color.red, bold: true, dim: true));
      expect(
        style.hashCode,
        const Style(fg: Color.red, bold: true, dim: true).hashCode,
      );
      expect(style == style.copyWith(dim: false), isFalse);
    });

    test('ScreenBuffer.clear fills with a style', () {
      const bg = Style(bg: Color.blue);
      final buf = ScreenBuffer(3, 2)..clear(bg);
      expect(buf.cellAt(2, 1), const Cell(' ', bg));
      buf.clear();
      expect(buf.cellAt(2, 1), Cell.blank);
    });
  });

  test('AnsiTerminalDriver base hooks do nothing', () {
    final driver = RecordingDriver()
      ..enter()
      ..present(ScreenBuffer(10, 2)..drawText(0, 0, 'hi', Style.none))
      ..leave();
    expect(driver.out.toString(), contains('hi'));
  });

  test('drawBar ignores an empty rect', () {
    final buf = ScreenBuffer(5, 1);
    drawBar(buf, Rect.empty, 'x', Style.none);
    expect(frameText(buf), '     ');
  });

  test('TabStrip cuts a label partly scrolled off its left edge', () {
    final labels = [for (var i = 0; i < 8; i++) ' t$i  ']; // 5 wide
    final buf = ScreenBuffer(30, 1)..drawText(0, 0, 'x' * 30, Style.none);
    TabStrip.render(
      buf,
      const Rect(4, 0, 13, 1),
      labels: labels,
      active: 7,
      gap: 0,
    );
    final row = frameText(buf);
    expect(row.substring(0, 4), 'xxxx');
    expect(row.substring(17), 'x' * 13);
    expect(row.substring(4, 17), endsWith(' t7  '));
  });

  test('pressEscape delivers a bare Escape to an app with a timer', () async {
    final term = FakeTerminal();
    final decoder = KeyDecoder();
    final got = <KeyEvent>[];
    final escape = LoneEscapeTimer(decoder, got.addAll);
    final sub = term.input.listen((bytes) {
      escape.cancel();
      got.addAll(decoder.decode(bytes));
      escape.arm();
    });
    await pressEscape(term);
    expect(got.single.type, KeyType.escape);
    escape.cancel();
    await sub.cancel();
  });
}
