import 'package:material_ui/material_ui.dart';

/// Colour roles. Widgets ask for a role, never a hex value, so a light theme
/// can be added later as a second instance.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.outline,
    required this.income,
    required this.expense,
    required this.accent,
    required this.text,
    required this.textMuted,
  });

  static const dark = AppPalette(
    background: Color(0xFF080D0C),
    surface: Color(0xFF10221B),
    surfaceHigh: Color(0xFF183027),
    outline: Color(0xFF223B31),
    income: Color(0xFF16A36A),
    expense: Color(0xFFF06464),
    accent: Color(0xFFD6AD62),
    text: Color(0xFFF4F5F2),
    textMuted: Color(0xFF9BA8A1),
  );

  final Color background;
  final Color surface;
  final Color surfaceHigh;
  final Color outline;
  final Color income;
  final Color expense;
  final Color accent;
  final Color text;
  final Color textMuted;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? o, double t) {
    if (o == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: l(background, o.background),
      surface: l(surface, o.surface),
      surfaceHigh: l(surfaceHigh, o.surfaceHigh),
      outline: l(outline, o.outline),
      income: l(income, o.income),
      expense: l(expense, o.expense),
      accent: l(accent, o.accent),
      text: l(text, o.text),
      textMuted: l(textMuted, o.textMuted),
    );
  }
}

extension PaletteContext on BuildContext {
  AppPalette get colors => Theme.of(this).extension<AppPalette>()!;
  TextTheme get texts => Theme.of(this).textTheme;
}
