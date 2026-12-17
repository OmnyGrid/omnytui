import '../core/geometry.dart';
import '../core/screen_buffer.dart';
import '../core/style.dart';
import 'theme.dart';

/// Paints a one-row bar: [rect]'s first row filled with [style] and [text]
/// one column in. The building block of section headers and status lines.
void drawBar(ScreenBuffer buf, Rect rect, String text, Style style) {
  if (rect.isEmpty) return;
  buf.fillRect(rect.left, rect.top, rect.width, 1, ' ', style);
  buf.drawText(rect.left + 1, rect.top, text, style, maxWidth: rect.width - 1);
}

/// Paints a strip of key hints, e.g. `↑↓ move  Enter open  ^Q quit`: each key
/// in the accent colour, bold, followed by its label. Hints that do not fit
/// are dropped from the right.
class KeyHints {
  const KeyHints._(); // coverage:ignore-line

  /// Renders [hints] (key, label) into the first row of [rect].
  static void render(
    ScreenBuffer buf,
    Rect rect,
    List<(String, String)> hints, {
    TuiTheme theme = TuiTheme.monochrome,
  }) {
    if (rect.isEmpty) return;
    final bar = theme.hintBar;
    buf.fillRect(rect.left, rect.top, rect.width, 1, ' ', bar);
    var x = rect.left + 1;
    for (final (key, label) in hints) {
      if (x >= rect.right) break;
      // Clipped to [rect]: a hint that does not fit is cut at its edge.
      x = buf.drawText(
        x,
        rect.top,
        key,
        bar.copyWith(fg: theme.accent, bold: true),
        maxWidth: rect.right - x,
      );
      if (x + 1 >= rect.right) break;
      x =
          buf.drawText(
            x + 1,
            rect.top,
            label,
            bar,
            maxWidth: rect.right - x - 1,
          ) +
          2;
    }
  }
}

/// Paints the bottom status line: a transient [message] (success or error,
/// with an optional recovery [hint]) when there is one, else the context
/// [text] of the current screen.
class StatusLine {
  const StatusLine._(); // coverage:ignore-line

  /// Renders the status line into the first row of [rect].
  static void render(
    ScreenBuffer buf,
    Rect rect,
    String text, {
    String? message,
    String? hint,
    bool isError = false,
    TuiTheme theme = TuiTheme.monochrome,
  }) {
    if (rect.isEmpty) return;
    if (message != null) {
      drawBar(
        buf,
        rect,
        hint == null ? message : '$message  ·  $hint',
        isError ? theme.error : theme.message,
      );
      return;
    }
    drawBar(buf, rect, text, theme.bar);
  }
}

/// A row of tabs (top-level screens, open files): the active tab highlighted,
/// scrolling horizontally so it stays visible when the labels overflow.
class TabStrip {
  const TabStrip._(); // coverage:ignore-line

  /// Renders [labels] into the first row of [rect], marking [active].
  ///
  /// Labels are drawn as given (include padding, e.g. `' 1 Relay '`), [gap]
  /// columns apart, starting [leading] columns in. [activeStyle] and
  /// [inactiveStyle] default to the theme's tab styles.
  static void render(
    ScreenBuffer buf,
    Rect rect, {
    required List<String> labels,
    required int active,
    int leading = 0,
    int gap = 0,
    Style? activeStyle,
    Style? inactiveStyle,
    Style? background,
    TuiTheme theme = TuiTheme.monochrome,
  }) {
    if (rect.isEmpty) return;
    buf.fillRect(
      rect.left,
      rect.top,
      rect.width,
      1,
      ' ',
      background ?? theme.tabBarBg,
    );
    final (:starts, :offset) = _layout(rect, labels, active, leading, gap);
    for (var i = 0; i < labels.length; i++) {
      final style = i == active
          ? activeStyle ?? theme.tabActive
          : inactiveStyle ?? theme.tabInactive;
      var col = rect.left + starts[i] - offset;
      var label = labels[i];
      if (col + label.length <= rect.left || col >= rect.right) continue;
      // A label scrolled partly off the left edge is cut there, so nothing
      // is drawn outside [rect] (a strip beside other content).
      if (col < rect.left) {
        label = String.fromCharCodes(label.runes.skip(rect.left - col));
        col = rect.left;
      }
      buf.drawText(col, rect.top, label, style, maxWidth: rect.right - col);
    }
  }

  /// The index of the tab drawn at screen column [x] (laid out exactly as
  /// [render] does), or `null` when no label is there.
  static int? tabAt(
    Rect rect, {
    required List<String> labels,
    required int active,
    required int x,
    int leading = 0,
    int gap = 0,
  }) {
    if (labels.isEmpty || x < rect.left || x >= rect.right) return null;
    final (:starts, :offset) = _layout(rect, labels, active, leading, gap);
    final col = x - rect.left + offset; // position along the unscrolled row
    for (var i = 0; i < labels.length; i++) {
      if (col >= starts[i] && col < starts[i] + labels[i].length) return i;
    }
    return null;
  }

  /// Each label's start along the unscrolled row, and the horizontal [offset]
  /// that keeps the [active] label in view. Shared by [render] and [tabAt] so
  /// a click always hits the label drawn there.
  static ({List<int> starts, int offset}) _layout(
    Rect rect,
    List<String> labels,
    int active,
    int leading,
    int gap,
  ) {
    final starts = <int>[];
    var x = leading;
    for (final l in labels) {
      starts.add(x);
      x += l.length + gap;
    }
    final total = labels.isEmpty ? 0 : x - gap;
    var offset = 0;
    if (total > rect.width && active >= 0 && active < labels.length) {
      final activeStart = starts[active];
      final activeEnd = activeStart + labels[active].length;
      if (activeEnd - offset > rect.width) offset = activeEnd - rect.width;
      if (activeStart < offset) offset = activeStart;
    }
    return (starts: starts, offset: offset);
  }
}
