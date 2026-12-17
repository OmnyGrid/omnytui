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

  /// The answer [key] gives: `true` for yes (`y`, Enter), `false` for no
  /// (`n`, Esc), `null` for any other key.
  ///
  /// For an app that must close the dialog before running the answer (e.g.
  /// so a busy message renders without it); otherwise use [handleKey].
  static bool? answer(KeyEvent key) {
    if (key.type == KeyType.enter) return true;
    if (key.type == KeyType.escape) return false;
    if (key.type != KeyType.char) return null;
    return switch (key.text) {
      'y' || 'Y' => true,
      'n' || 'N' => false,
      _ => null,
    };
  }

  /// Handles [key]; returns `true` when the dialog closed (answered).
  Future<bool> handleKey(KeyEvent key) async {
    switch (answer(key)) {
      case true:
        await onYes();
        return true;
      case false:
        onNo?.call();
        return true;
      case null:
        return false;
    }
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
