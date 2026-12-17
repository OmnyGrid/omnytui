import '../core/geometry.dart';
import '../core/key.dart';
import '../core/screen_buffer.dart';
import 'input_dialog.dart';
import 'palette.dart';
import 'theme.dart';

/// A pending yes/no question (e.g. "Remove this?"). While open it captures
/// input: `y`/Enter runs [onYes], `n`/Esc runs [onNo] (if set); any other key
/// is ignored.
class Confirm {
  Confirm({
    required this.title,
    required this.hint,
    required this.onYes,
    this.onNo,
  });

  /// The question, on the dialog's border.
  final String title;

  /// The line under it, e.g. `y = remove · n = keep`.
  final String hint;

  /// Runs on yes.
  final Future<void> Function() onYes;

  /// Runs on no.
  final void Function()? onNo;

  /// Handles [key]; returns `true` when the dialog closed (answered).
  Future<bool> handleKey(KeyEvent key) async {
    final yes =
        key.type == KeyType.enter ||
        (key.type == KeyType.char && (key.text == 'y' || key.text == 'Y'));
    final no =
        key.type == KeyType.escape ||
        (key.type == KeyType.char && (key.text == 'n' || key.text == 'N'));
    if (yes) {
      await onYes();
      return true;
    }
    if (no) {
      onNo?.call();
      return true;
    }
    return false;
  }

  /// Renders the dialog centred over [full].
  void render(
    ScreenBuffer buf,
    Rect full, {
    TuiTheme theme = TuiTheme.monochrome,
  }) {
    InputDialog.render(
      buf,
      full,
      title: title,
      value: '',
      hint: hint,
      borderStyle: Palette.dialogBg.copyWith(fg: theme.accent),
    );
  }
}
