import '../core/style.dart';
import 'palette.dart';

/// The colours the generic widgets ([Form], [Pager], [Confirm], [KeyHints],
/// [StatusLine], [TabStrip], [ListView], [KeyValueView]) paint with.
///
/// The default ([TuiTheme.monochrome]) is the neutral, blue-free dashboard
/// look: a light accent for titles, hint keys and focus, gray bars, and a
/// mid-gray selected row. Semantic colours (green for success, red for
/// errors) come from [Palette]. An app passes its own theme to change the
/// look of every widget in one place.
class TuiTheme {
  const TuiTheme({
    this.accent = const Color.indexed(253),
    this.accentDim = const Color.indexed(245),
    this.background = Palette.editorBg,
    this.panel = Palette.panelBg,
    this.bar = const Style(fg: Color.indexed(231), bg: Color.indexed(238)),
    this.barAlt = Palette.statusBarAlt,
    this.rowSelected = const Style(
      fg: Color.indexed(231),
      bg: Color.indexed(240),
      bold: true,
    ),
    this.rowNormal = Palette.treeFile,
    this.hintBar = Palette.hintBar,
    this.message = Palette.statusMessage,
    this.error = Palette.statusError,
    this.tabActive = Palette.tabActive,
    this.tabInactive = Palette.tabInactive,
    this.tabBarBg = Palette.tabBarBg,
    this.label = const Color.indexed(245),
    this.value = const Color.indexed(252),
    this.suggestion = const Color.indexed(243),
    this.suggestionFocused = const Color.indexed(249),
  });

  /// The default theme: neutral grays with a light accent.
  static const monochrome = TuiTheme();

  /// Primary accent: titles, hint keys and focus markers.
  final Color accent;

  /// Secondary accent: section headings and secondary labels.
  final Color accentDim;

  /// The screen background.
  final Style background;

  /// The background of modal panels (forms, pagers).
  final Style panel;

  /// Section header and status bars.
  final Style bar;

  /// The secondary bar under a section header (context lines).
  final Style barAlt;

  /// A selected or focused row.
  final Style rowSelected;

  /// An unselected row.
  final Style rowNormal;

  /// The key-hint strip.
  final Style hintBar;

  /// A transient success or info message on the status line.
  final Style message;

  /// A transient error message on the status line.
  final Style error;

  /// The active tab of a [TabStrip].
  final Style tabActive;

  /// An inactive tab of a [TabStrip].
  final Style tabInactive;

  /// The [TabStrip] background.
  final Style tabBarBg;

  /// The foreground of field and row labels.
  final Color label;

  /// The foreground of values.
  final Color value;

  /// The foreground of a form field's suggestion, shown (in italics) in an
  /// empty text field that does not have focus: well darker than [value],
  /// so it does not pass for a typed value where italics do not render.
  final Color suggestion;

  /// The same on the focused row ([rowSelected]), where [suggestion] would
  /// be too dark to read; still darker than the row's own text.
  final Color suggestionFocused;

  /// The style of a section heading in a [KeyValueView].
  Style get heading => background.copyWith(fg: accentDim, bold: true);
}
