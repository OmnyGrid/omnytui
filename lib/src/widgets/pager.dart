import '../core/geometry.dart';
import '../core/key.dart';
import '../core/screen_buffer.dart';
import 'bars.dart';
import 'theme.dart';

/// A read-only, full-screen scrollable text view (file diffs, reports, logs).
/// ↑/↓, PgUp/PgDn and Home/End scroll; Esc, Enter or `q` close it.
class Pager {
  Pager(this.title, this.lines);

  /// The title bar text.
  final String title;

  /// The text, one entry per line.
  final List<String> lines;

  /// The first line shown.
  int scroll = 0;

  int get _maxScroll => lines.isEmpty ? 0 : lines.length - 1;

  /// Handles [key]; returns `true` when the pager closed. [pageSize] is how
  /// many lines PgUp/PgDn move.
  bool handleKey(KeyEvent key, {required int pageSize}) {
    final page = pageSize < 1 ? 1 : pageSize;
    switch (key.type) {
      case KeyType.escape:
      case KeyType.enter:
        return true;
      case KeyType.up:
        scroll = (scroll - 1).clamp(0, _maxScroll);
      case KeyType.down:
        scroll = (scroll + 1).clamp(0, _maxScroll);
      case KeyType.pageUp:
        scroll = (scroll - page).clamp(0, _maxScroll);
      case KeyType.pageDown:
        scroll = (scroll + page).clamp(0, _maxScroll);
      case KeyType.home:
        scroll = 0;
      case KeyType.end:
        scroll = _maxScroll;
      case KeyType.char:
        if (key.text == 'q') return true;
      default:
        break;
    }
    return false;
  }

  /// Renders the pager over all of [full]: a title bar, the lines from
  /// [scroll], and a hint bar.
  void render(
    ScreenBuffer buf,
    Rect full, {
    TuiTheme theme = TuiTheme.monochrome,
  }) {
    buf.fillRect(
      full.left,
      full.top,
      full.width,
      full.height,
      ' ',
      theme.panel,
    );
    drawBar(
      buf,
      Rect(full.left, full.top, full.width, 1),
      ' $title',
      theme.bar.copyWith(bold: true),
    );
    final listTop = full.top + 1;
    final listH = (full.height - 2).clamp(0, full.height);
    for (var i = 0; i < listH; i++) {
      final idx = scroll + i;
      if (idx >= lines.length) break;
      buf.drawText(
        full.left + 1,
        listTop + i,
        lines[idx],
        theme.panel.copyWith(fg: theme.value),
        maxWidth: full.width - 2,
      );
    }
    drawBar(
      buf,
      Rect(full.left, full.bottom - 1, full.width, 1),
      ' ↑↓/PgUp/PgDn scroll · Esc/q close',
      theme.hintBar,
    );
  }
}
