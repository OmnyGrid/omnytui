import '../core/geometry.dart';
import '../core/screen_buffer.dart';
import '../core/style.dart';
import 'theme.dart';

/// One row of a [KeyValueView]: a section heading (just [label]), or a
/// [label]/[value] pair whose value may carry its own [color] (e.g. green
/// "online").
class KeyValueRow {
  /// A section heading.
  const KeyValueRow.heading(this.label)
    : heading = true,
      value = '',
      color = null;

  /// A label/value pair.
  const KeyValueRow(this.label, this.value, {this.color}) : heading = false;

  /// Whether this row is a section heading.
  final bool heading;

  /// The heading text, or the label.
  final String label;

  /// The value (empty for a heading).
  final String value;

  /// The value's colour, or `null` for the theme's.
  final Color? color;
}

/// A sectioned, scrollable label/value list (an "info" screen). Long values
/// wrap onto continuation lines; a blank line separates sections.
class KeyValueView {
  const KeyValueView._(); // coverage:ignore-line

  /// Draws [rows] into [area] from [scroll] down and returns [scroll]
  /// clamped to the content, for the caller to keep.
  static int render(
    ScreenBuffer buf,
    Rect area,
    List<KeyValueRow> rows, {
    int scroll = 0,
    int labelWidth = 14,
    TuiTheme theme = TuiTheme.monochrome,
  }) {
    if (area.isEmpty) return scroll;
    final valueX = area.left + labelWidth + 4;
    final valueW = (area.right - valueX - 1).clamp(1, area.width);
    final labelStyle = theme.background.copyWith(fg: theme.label);
    final valueStyle = theme.background.copyWith(fg: theme.value);

    // Lay the rows out first (long values wrap onto continuation lines) so
    // the scroll offset can be clamped to the real content height.
    final lines = <KeyValueRow>[];
    for (final row in rows) {
      if (row.heading) {
        // A blank line before every section but the first.
        if (lines.isNotEmpty) lines.add(const KeyValueRow('', ''));
        lines.add(row);
        continue;
      }
      final wrapped = wrapText(row.value, valueW);
      for (var i = 0; i < wrapped.length; i++) {
        lines.add(
          KeyValueRow(i == 0 ? row.label : '', wrapped[i], color: row.color),
        );
      }
    }

    final maxScroll = (lines.length - area.height).clamp(0, lines.length);
    final top = scroll.clamp(0, maxScroll);
    for (var i = 0; i < area.height; i++) {
      final idx = top + i;
      if (idx >= lines.length) break;
      final line = lines[idx];
      final y = area.top + i;
      if (line.heading) {
        buf.drawText(
          area.left + 1,
          y,
          line.label,
          theme.heading,
          maxWidth: area.width - 2,
        );
        continue;
      }
      final color = line.color;
      buf.drawText(
        area.left + 3,
        y,
        line.label,
        labelStyle,
        maxWidth: labelWidth,
      );
      buf.drawText(
        valueX,
        y,
        line.value,
        color == null ? valueStyle : valueStyle.copyWith(fg: color),
        maxWidth: valueW,
      );
    }
    return top;
  }
}

/// Splits [text] into lines of at most [width] columns, breaking at the last
/// space that fits (or mid-word when a word is longer than [width]).
///
/// Measures and cuts in runes, as [ScreenBuffer.drawText] paints one rune per
/// column, so text outside the BMP (emoji) neither wraps early nor splits a
/// surrogate pair.
List<String> wrapText(String text, int width) {
  var rest = text.runes.toList();
  if (width <= 0 || rest.length <= width) return [text];
  const space = 0x20;
  final out = <String>[];
  while (rest.length > width) {
    var cut = rest.lastIndexOf(space, width);
    if (cut <= 0) cut = width;
    out.add(String.fromCharCodes(rest.sublist(0, cut)).trimRight());
    rest = rest.sublist(cut);
    while (rest.isNotEmpty && rest.first == space) {
      rest = rest.sublist(1);
    }
  }
  if (rest.isNotEmpty) out.add(String.fromCharCodes(rest));
  return out;
}
