import '../core/geometry.dart';
import '../core/key.dart';
import '../core/screen_buffer.dart';
import 'theme.dart';

/// The kind of a [FormField].
enum FormFieldKind {
  /// Free text, edited by typing and Backspace.
  text,

  /// Free text shown as bullets (tokens, passwords).
  secret,

  /// On/off, flipped with Space or ←/→.
  toggle,

  /// One of [FormField.choices], cycled with Space or ←/→.
  choice,
}

/// One editable field of a [Form].
class FormField {
  /// A text field holding [value].
  ///
  /// [suggest], when given, offers a value while the field is empty: it is
  /// shown dimmed in the field, and → fills it in (see [suggestion]). It is
  /// called on every render, so it may depend on other fields of the form.
  FormField.text(
    this.label, {
    this.value = '',
    this.help,
    this.key,
    this.suggest,
  }) : kind = FormFieldKind.text,
       choices = const [];

  /// A secret field (shown as bullets), starting empty.
  FormField.secret(this.label, {this.help, this.key})
    : kind = FormFieldKind.secret,
      value = '',
      choices = const [],
      suggest = null;

  /// A toggle, [on] or off.
  FormField.toggle(this.label, {bool on = false, this.help, this.key})
    : kind = FormFieldKind.toggle,
      value = on ? 'on' : 'off',
      choices = const [],
      suggest = null;

  /// A choice among [choices], starting at [value] (default: the first).
  FormField.choice(
    this.label,
    this.choices, {
    String? value,
    this.help,
    this.key,
  }) : kind = FormFieldKind.choice,
       value = value ?? (choices.isEmpty ? '' : choices.first),
       suggest = null;

  /// The label shown left of the value.
  final String label;

  /// What the field is.
  final FormFieldKind kind;

  /// The values of a [FormFieldKind.choice] field.
  final List<String> choices;

  /// A one-line explanation, shown under the form while the field has focus.
  final String? help;

  /// An identifier for the caller (e.g. the config key the field edits), so a
  /// submit handler can find fields without relying on their order.
  final String? key;

  /// Computes the value a text field offers while empty (`null` or empty:
  /// none). See [FormField.text].
  final String? Function()? suggest;

  /// The current value: the text, `on`/`off` for a toggle, or the choice.
  String value;

  /// The value offered now: [suggest]'s answer while the field is empty,
  /// else `null`.
  String? get suggestion {
    if (value.isNotEmpty) return null;
    final s = suggest?.call();
    return s == null || s.isEmpty ? null : s;
  }

  /// Fills an empty field with its [suggestion]; returns whether it did.
  bool acceptSuggestion() {
    final s = suggestion;
    if (s == null) return false;
    value = s;
    return true;
  }

  /// Whether a toggle is on.
  bool get isOn => value == 'on';

  /// Whether the field takes typed text.
  bool get isTextual =>
      kind == FormFieldKind.text || kind == FormFieldKind.secret;

  /// Moves a toggle or choice by [delta] (±1).
  void cycle(int delta) {
    if (kind == FormFieldKind.toggle) {
      value = isOn ? 'off' : 'on';
    } else if (kind == FormFieldKind.choice && choices.isNotEmpty) {
      final i = choices.indexOf(value);
      value = choices[(i + delta + choices.length) % choices.length];
    }
  }
}

/// A modal multi-field input form. While open it captures every key:
///
/// - ↑/↓ and Tab/Shift-Tab move the focus; Enter moves to the next field;
///   Home goes to the first field and End to the Submit row.
/// - Enter on the Submit row runs [onSubmit]: `true` closes the form, `false`
///   keeps it open (e.g. after a validation error the app reported).
/// - Typing and Backspace edit text; Space and ←/→ flip toggles and cycle
///   choices.
/// - → in an empty text field fills in its [FormField.suggestion], shown
///   dimmed in the field.
/// - Esc cancels ([onCancel], if set).
class Form {
  Form({
    required this.title,
    required this.fields,
    required this.onSubmit,
    this.onCancel,
    this.hint,
    this.submitLabel = 'Submit',
    this.labelWidth = 14,
    this.maxWidth = 74,
  });

  /// The title at the top of the panel.
  final String title;

  /// The fields, in focus order.
  final List<FormField> fields;

  /// Runs on Submit; returns whether the form should close.
  final Future<bool> Function(List<FormField> fields) onSubmit;

  /// Runs when the form is cancelled with Esc.
  final void Function()? onCancel;

  /// A short line shown beside the Submit button.
  final String? hint;

  /// The Submit button's text.
  final String submitLabel;

  /// Columns given to labels; longer labels are cut.
  final int labelWidth;

  /// The widest the panel grows.
  final int maxWidth;

  /// Shown on the help row while the focused field offers a suggestion.
  static const _acceptHint = '→ accepts the suggestion';

  /// Focus index; `fields.length` is the Submit row.
  int focus = 0;

  /// The first field row drawn, when the fields do not all fit.
  int _scroll = 0;

  /// The focused field, or `null` on the Submit row.
  FormField? get focused => focus < fields.length ? fields[focus] : null;

  /// The field with [key], or `null`.
  FormField? field(String key) {
    for (final f in fields) {
      if (f.key == key) return f;
    }
    return null;
  }

  /// Handles [key]; returns `true` when the form closed (cancelled, or
  /// submitted and accepted).
  Future<bool> handleKey(KeyEvent key) async {
    final n = fields.length + 1; // + Submit row
    final field = focused;
    switch (key.type) {
      case KeyType.escape:
        onCancel?.call();
        return true;
      case KeyType.up:
      case KeyType.backTab:
        focus = (focus - 1 + n) % n;
      case KeyType.down:
      case KeyType.tab:
        focus = (focus + 1) % n;
      case KeyType.home:
        focus = 0;
      case KeyType.end:
        focus = fields.length;
      case KeyType.enter:
        if (focus == fields.length) return onSubmit(fields);
        focus = (focus + 1) % n;
      case KeyType.right when field != null && field.isTextual:
        field.acceptSuggestion();
      case KeyType.left:
      case KeyType.right:
        field?.cycle(key.type == KeyType.right ? 1 : -1);
      case KeyType.backspace:
        if (field != null && field.isTextual && field.value.isNotEmpty) {
          final runes = field.value.runes.toList()..removeLast();
          field.value = String.fromCharCodes(runes);
        }
      case KeyType.char:
        if (field == null || key.text.isEmpty) break;
        if (!field.isTextual && key.text == ' ') {
          field.cycle(1);
        } else if (field.isTextual) {
          field.value += key.text;
        }
      default:
        break;
    }
    return false;
  }

  /// Renders the form as a panel centred over [full].
  void render(
    ScreenBuffer buf,
    Rect full, {
    TuiTheme theme = TuiTheme.monochrome,
  }) {
    // Too small to show a form (a terminal resized very short): draw nothing
    // rather than fail, and draw again once there is room.
    if (full.height < 3 || full.width < 1) return;
    // While the focused field shows a suggestion, the help row says how to
    // take it, ahead of the field's own help (which may be cut).
    final suggesting = focused?.suggestion != null;
    final help = suggesting
        ? [_acceptHint, ?focused?.help].join(' · ')
        : focused?.help;
    // A help row is reserved whenever any field has help or may suggest, so
    // the panel keeps its size and place as the focus moves.
    final helpRows = fields.any((f) => f.help != null || f.suggest != null)
        ? 1
        : 0;
    // Title, blank, fields, Submit, help (or padding).
    final wanted = fields.length + 4 + helpRows;
    final w = (full.width - 8).clamp(20, maxWidth < 20 ? 20 : maxWidth);
    final h = wanted.clamp(3, full.height);
    final x = full.left + ((full.width - w) ~/ 2).clamp(0, full.width);
    final y = full.top + ((full.height - h) ~/ 2).clamp(0, full.height);
    buf.fillRect(x, y, w, h, ' ', theme.panel);
    buf.drawText(
      x + 2,
      y,
      title,
      theme.panel.copyWith(fg: theme.accent, bold: true),
      maxWidth: w - 4,
    );

    // Rows available for fields: everything but the title, the blank line,
    // the Submit row and the help line. Scroll so the focused field is shown.
    // A form may have no fields (a submit-only confirmation).
    final fieldRows = fields.isEmpty
        ? 0
        : (h - 4 - helpRows).clamp(1, fields.length);
    if (focus < fields.length) {
      if (focus < _scroll) _scroll = focus;
      if (focus >= _scroll + fieldRows) _scroll = focus - fieldRows + 1;
    }
    _scroll = _scroll.clamp(0, (fields.length - fieldRows).clamp(0, 1 << 20));

    var fy = y + 2;
    for (var i = _scroll; i < fields.length && i < _scroll + fieldRows; i++) {
      final f = fields[i];
      final shown = switch (f.kind) {
        FormFieldKind.secret => '•' * f.value.length,
        FormFieldKind.toggle => f.isOn ? 'yes' : 'no',
        FormFieldKind.choice || FormFieldKind.text => f.value,
      };
      fy = fieldRow(
        buf,
        x + 2,
        fy,
        w - 4,
        f.label,
        shown,
        focused: focus == i,
        caret: f.isTextual,
        labelWidth: labelWidth,
        theme: theme,
        suggestion: f.suggestion,
      );
    }
    if (fy < y + h) {
      final onSubmit = focus == fields.length;
      final style = onSubmit
          ? theme.bar.copyWith(bold: true)
          : theme.tabInactive;
      final buttonWidth = submitLabel.length + 6;
      buf.fillRect(x + 2, fy, buttonWidth, 1, ' ', style);
      buf.drawText(x + 4, fy, submitLabel, style);
      final hintText = hint;
      final hintX = x + 4 + buttonWidth;
      if (hintText != null && hintX + 1 < x + w) {
        buf.drawText(
          hintX,
          fy,
          hintText,
          theme.panel.copyWith(fg: theme.accentDim),
          maxWidth: (x + w) - hintX - 1,
        );
      }
    }
    if (help != null && fy + 1 < y + h) {
      buf.drawText(
        x + 2,
        fy + 1,
        help,
        theme.panel.copyWith(fg: theme.accentDim),
        maxWidth: w - 4,
      );
    }
  }

  /// Paints one `label: value` row at ([x], [y]) in [width] columns and
  /// returns the next row. The value box is highlighted when [focused], with
  /// a caret after the text when [caret] is set. When [value] is empty, a
  /// [suggestion] is drawn after the caret in italics, in
  /// [TuiTheme.suggestion] (or [TuiTheme.suggestionFocused] when [focused]),
  /// cut to the value box.
  /// Also used for forms an app lays out itself (e.g. a login screen).
  static int fieldRow(
    ScreenBuffer buf,
    int x,
    int y,
    int width,
    String label,
    String value, {
    required bool focused,
    bool caret = false,
    int labelWidth = 14,
    TuiTheme theme = TuiTheme.monochrome,
    String? suggestion,
  }) {
    final labelStyle = theme.background.copyWith(fg: theme.label);
    final valueStyle = focused ? theme.rowSelected : theme.rowNormal;
    buf.drawText(x, y, '$label:', labelStyle, maxWidth: labelWidth);
    final vx = x + labelWidth + 1;
    final vw = (width - labelWidth - 1).clamp(1, width);
    buf.fillRect(vx, y, vw, 1, ' ', valueStyle);
    final shown = caret && focused ? '$value▏' : value;
    buf.drawText(vx + 1, y, shown, valueStyle, maxWidth: vw - 1);
    if (value.isEmpty && suggestion != null && suggestion.isNotEmpty) {
      // After the caret, if drawn, so typing visibly starts before it.
      final sx = vx + 1 + shown.length;
      final room = vx + vw - sx;
      if (room > 0) {
        buf.drawText(
          sx,
          y,
          suggestion,
          valueStyle.copyWith(
            fg: focused ? theme.suggestionFocused : theme.suggestion,
            bold: false,
            italic: true,
          ),
          maxWidth: room,
        );
      }
    }
    return y + 1;
  }
}
