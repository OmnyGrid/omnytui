import 'package:omnytui/omnytui.dart';
import 'package:omnytui/testing.dart';
import 'package:test/test.dart';

KeyEvent key(List<int> bytes) => KeyDecoder().decode(bytes).single;
KeyEvent char(String c) => key(c.codeUnits);

/// Decodes a bare Escape (a lone ESC byte), which the decoder only reports
/// once its timeout flushes it.
KeyEvent escape() {
  final decoder = KeyDecoder()..decode(const [27]);
  return decoder.flush().single;
}

String render(void Function(ScreenBuffer buf, Rect full) paint) {
  final buf = ScreenBuffer(60, 16);
  paint(buf, const Rect(0, 0, 60, 16));
  return frameText(buf);
}

void main() {
  group('Form', () {
    late List<List<String>> submitted;
    late bool accept;
    late bool cancelled;

    Form newForm() => Form(
      title: 'Upstream',
      hint: 'Esc cancels',
      fields: [
        FormField.text('id', value: 'pub', key: 'id', help: 'A short name'),
        FormField.secret('token', key: 'token'),
        FormField.toggle('http', key: 'http'),
        FormField.choice('mode', ['none', 'token'], key: 'mode'),
      ],
      onSubmit: (fields) async {
        submitted.add([for (final f in fields) f.value]);
        return accept;
      },
      onCancel: () => cancelled = true,
    );

    setUp(() {
      submitted = [];
      accept = true;
      cancelled = false;
    });

    test('edits text, secrets, toggles and choices, then submits', () async {
      final form = newForm();
      expect(await form.handleKey(key(Keys.backspace)), isFalse);
      await form.handleKey(char('x'));
      expect(form.field('id')!.value, 'pux');
      await form.handleKey(key(Keys.down));
      await form.handleKey(char('s'));
      await form.handleKey(key(Keys.tab));
      await form.handleKey(char(' '));
      expect(form.field('http')!.isOn, isTrue);
      await form.handleKey(key(Keys.enter)); // next field
      await form.handleKey(key(Keys.right));
      expect(form.field('mode')!.value, 'token');
      await form.handleKey(key(Keys.left));
      await form.handleKey(char(' '));
      await form.handleKey(key(Keys.down)); // Submit row
      expect(form.focused, isNull);
      expect(await form.handleKey(key(Keys.enter)), isTrue);
      expect(submitted.single, ['pux', 's', 'on', 'token']);
    });

    test('stays open when the submit handler refuses', () async {
      accept = false;
      final form = newForm()..focus = 4;
      expect(await form.handleKey(key(Keys.enter)), isFalse);
      expect(submitted, hasLength(1));
    });

    test('Esc cancels; up wraps to Submit; Home and End', () async {
      final form = newForm();
      await form.handleKey(key(Keys.up));
      expect(form.focus, 4);
      await form.handleKey(key(Keys.home));
      expect(form.focus, 0);
      await form.handleKey(key(Keys.end));
      expect(form.focused, isNull);
      expect(await form.handleKey(escape()), isTrue);
      expect(cancelled, isTrue);
    });

    test('renders labels, masked secrets and the focused help', () {
      final form = newForm();
      form.field('token')!.value = 'abc';
      final text = render((buf, full) => form.render(buf, full));
      expect(text, contains('Upstream'));
      expect(text, contains('id:'));
      expect(text, contains('pub▏'));
      expect(text, contains('•••'));
      expect(text, contains('no'));
      expect(text, contains('Submit'));
      expect(text, contains('Esc cancels'));
      expect(text, contains('A short name'));
    });

    test('scrolls to keep the focused field visible', () {
      final form = Form(
        title: 'Many',
        fields: [for (var i = 0; i < 30; i++) FormField.text('f$i')],
        onSubmit: (_) async => true,
      )..focus = 25;
      final text = render((buf, full) => form.render(buf, full));
      expect(text, contains('f25:'));
      expect(text, isNot(contains('f0:')));
    });
  });

  group('Pager', () {
    test('scrolls and closes', () {
      final pager = Pager('Log', [for (var i = 0; i < 50; i++) 'line $i']);
      expect(pager.handleKey(key(Keys.down), pageSize: 10), isFalse);
      expect(pager.scroll, 1);
      pager.handleKey(key(Keys.pageDown), pageSize: 10);
      expect(pager.scroll, 11);
      pager.handleKey(key(Keys.end), pageSize: 10);
      expect(pager.scroll, 49);
      pager.handleKey(key(Keys.home), pageSize: 10);
      pager.handleKey(key(Keys.up), pageSize: 10);
      expect(pager.scroll, 0);
      pager.handleKey(key(Keys.pageUp), pageSize: 0);
      expect(pager.handleKey(char('q'), pageSize: 10), isTrue);
      expect(pager.handleKey(key(Keys.enter), pageSize: 10), isTrue);
      expect(pager.handleKey(escape(), pageSize: 10), isTrue);
    });

    test('renders the title, lines and hints', () {
      final pager = Pager('Diff', ['+ added', '- removed'])..scroll = 1;
      final text = render((buf, full) => pager.render(buf, full));
      expect(text, contains('Diff'));
      expect(text, contains('- removed'));
      expect(text, isNot(contains('+ added')));
      expect(text, contains('Esc/q close'));
    });
  });

  group('Confirm', () {
    test('yes runs onYes, no runs onNo, other keys are ignored', () async {
      var yes = 0;
      var no = 0;
      Confirm make() => Confirm(
        title: 'Remove?',
        hint: 'y/n',
        onYes: () async => yes++,
        onNo: () => no++,
      );
      expect(await make().handleKey(char('x')), isFalse);
      expect(await make().handleKey(char('y')), isTrue);
      expect(await make().handleKey(key(Keys.enter)), isTrue);
      expect(await make().handleKey(char('N')), isTrue);
      expect(await make().handleKey(escape()), isTrue);
      expect((yes, no), (2, 2));
      final text = render((buf, full) => make().render(buf, full));
      expect(text, contains('Remove?'));
      expect(text, contains('y/n'));
    });
  });

  group('ListView', () {
    test('moves, pages and scrolls the selection into view', () {
      final state = ListState();
      expect(state.handleKey(key(Keys.down), count: 0), isFalse);
      expect(state.handleKey(char('a'), count: 5), isFalse);
      state.handleKey(key(Keys.down), count: 5);
      state.handleKey(key(Keys.pageDown), count: 5, pageSize: 10);
      expect(state.selected, 4);
      state.handleKey(key(Keys.home), count: 5);
      state.handleKey(key(Keys.end), count: 5);
      state.handleKey(key(Keys.pageUp), count: 5, pageSize: 2);
      state.handleKey(key(Keys.up), count: 5);
      expect(state.selected, 1);

      state.selected = 40;
      final painted = <(int, bool)>[];
      final buf = ScreenBuffer(20, 5);
      ListView.render(
        buf,
        const Rect(0, 0, 20, 5),
        state,
        count: 50,
        paintRow: (i, row, selected) => painted.add((i, selected)),
      );
      expect(painted.first, (36, false));
      expect(painted.last, (40, true));

      state.clampTo(3);
      expect(state.selected, 2);
      state.clampTo(0);
      expect((state.selected, state.scroll), (0, 0));
      state.ensureVisible(0, 5);
      expect(state.scroll, 0);
    });
  });

  group('KeyValueView', () {
    test('wraps values, separates sections and clamps the scroll', () {
      final rows = [
        const KeyValueRow.heading('Relay'),
        const KeyValueRow('Status', 'ok', color: Color.green),
        const KeyValueRow.heading('Routes'),
        KeyValueRow('/', 'pub-dev ${'x' * 80}'),
      ];
      late int scroll;
      final text = render((buf, full) {
        scroll = KeyValueView.render(buf, full, rows, scroll: 99);
      });
      expect(scroll, 0);
      expect(text, contains('Relay'));
      expect(text, contains('Status'));
      expect(text, contains('Routes'));
      expect(text, contains('pub-dev'));
      expect(wrapText('a b c', 0), ['a b c']);
      expect(wrapText('abcdef', 2), ['ab', 'cd', 'ef']);
      expect(wrapText('ab  cd', 3), ['ab', 'cd']);
    });
  });

  group('bars', () {
    test('KeyHints, StatusLine and TabStrip', () {
      var text = render(
        (buf, full) => KeyHints.render(buf, full, const [
          ('^Q', 'quit'),
          ('r', 'refresh'),
        ]),
      );
      expect(text, contains('^Q quit'));
      expect(text, contains('r refresh'));

      text = render((buf, full) => StatusLine.render(buf, full, 'context'));
      expect(text, contains('context'));
      text = render(
        (buf, full) => StatusLine.render(
          buf,
          full,
          'context',
          message: 'Failed',
          hint: 'retry',
          isError: true,
        ),
      );
      expect(text, contains('Failed  ·  retry'));
      text = render(
        (buf, full) => StatusLine.render(buf, full, 'c', message: 'Saved'),
      );
      expect(text, contains('Saved'));

      final labels = [for (var i = 0; i < 10; i++) ' tab$i ']; // 7 wide
      const rect = Rect(0, 0, 20, 1);
      final buf = ScreenBuffer(20, 1);
      TabStrip.render(buf, rect, labels: labels, active: 9, gap: 1);
      expect(frameText(buf), contains('tab9'));
      expect(frameText(buf), isNot(contains('tab0')));
      final x = frameText(buf).indexOf('tab9');
      expect(TabStrip.tabAt(rect, labels: labels, active: 9, x: x, gap: 1), 9);
      expect(TabStrip.tabAt(rect, labels: labels, active: 9, x: 99), isNull);
      expect(TabStrip.tabAt(rect, labels: const [], active: 0, x: 1), isNull);
      expect(
        TabStrip.tabAt(
          rect,
          labels: const [' a '],
          active: 0,
          x: 10,
          leading: 1,
        ),
        isNull,
      );
      TabStrip.render(buf, Rect.empty, labels: labels, active: 0);
    });
  });

  group('testing helpers', () {
    test('FakeTerminal records frames, input and resizes', () async {
      final term = FakeTerminal(cols: 10, rows: 2);
      final input = <List<int>>[];
      final resizes = <void>[];
      term.input.listen(input.add);
      term.resizeEvents.listen(resizes.add);
      term
        ..enter()
        ..sendKeys('ab')
        ..send(Keys.ctrl('q'))
        ..resize(20, 4)
        ..present(ScreenBuffer(20, 4)..drawText(0, 0, 'hi', Style.none))
        ..invalidate();
      await pump();
      expect(term.entered, isTrue);
      expect(term.enterCount, 1);
      expect(term.size, (cols: 20, rows: 4));
      expect(input, [
        [97, 98],
        [17],
      ]);
      expect(resizes, hasLength(1));
      expect(frameText(term.lastFrame), startsWith('hi'));
      expect(frameText(null), '');
      term.leave();
      expect(term.entered, isFalse);
      await term.closeInput();
    });
  });
}
