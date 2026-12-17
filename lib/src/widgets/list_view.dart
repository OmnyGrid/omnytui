import '../core/geometry.dart';
import '../core/key.dart';
import '../core/screen_buffer.dart';

/// The selection and scroll position of a vertical list. Kept apart from the
/// items so an app can hold one per screen and re-render the list from its
/// own data each frame.
class ListState {
  /// The selected index.
  int selected = 0;

  /// The first row shown.
  int scroll = 0;

  /// Clamps [selected] to a list of [count] items (e.g. after a refresh
  /// removed some).
  void clampTo(int count) {
    if (count <= 0) {
      selected = 0;
      scroll = 0;
      return;
    }
    if (selected >= count) selected = count - 1;
    if (selected < 0) selected = 0;
  }

  /// Moves the selection for [key] in a list of [count] items, [pageSize]
  /// rows per page: ↑/↓, PgUp/PgDn, Home/End. Returns whether the key was a
  /// movement key (so the caller can stop routing it).
  bool handleKey(KeyEvent key, {required int count, int pageSize = 10}) {
    if (count <= 0) return false;
    final page = pageSize < 1 ? 1 : pageSize;
    final last = count - 1;
    switch (key.type) {
      case KeyType.up:
      case KeyType.wheelUp:
        selected = (selected - 1).clamp(0, last);
      case KeyType.down:
      case KeyType.wheelDown:
        selected = (selected + 1).clamp(0, last);
      case KeyType.pageUp:
        selected = (selected - page).clamp(0, last);
      case KeyType.pageDown:
        selected = (selected + page).clamp(0, last);
      case KeyType.home:
        selected = 0;
      case KeyType.end:
        selected = last;
      default:
        return false;
    }
    return true;
  }

  /// Adjusts [scroll] so [selected] is within [height] visible rows of a
  /// list of [count] items.
  void ensureVisible(int height, int count) {
    if (height <= 0 || count <= 0) {
      scroll = 0;
      return;
    }
    if (selected < scroll) scroll = selected;
    if (selected >= scroll + height) scroll = selected - height + 1;
    final maxScroll = count - height;
    if (scroll > maxScroll) scroll = maxScroll < 0 ? 0 : maxScroll;
    if (scroll < 0) scroll = 0;
  }
}

/// Paints a vertical list: scrolls [state] so the selection is visible, then
/// calls [paintRow] for each visible item with its one-row rect and whether
/// it is selected. Rows and their styles are left to the app.
class ListView {
  const ListView._(); // coverage:ignore-line

  /// Renders [count] items into [rect].
  static void render(
    ScreenBuffer buf,
    Rect rect,
    ListState state, {
    required int count,
    required void Function(int index, Rect row, bool selected) paintRow,
  }) {
    if (rect.isEmpty) return;
    state
      ..clampTo(count)
      ..ensureVisible(rect.height, count);
    for (var i = 0; i < rect.height; i++) {
      final index = state.scroll + i;
      if (index >= count) break;
      paintRow(
        index,
        Rect(rect.left, rect.top + i, rect.width, 1),
        index == state.selected,
      );
    }
  }
}
