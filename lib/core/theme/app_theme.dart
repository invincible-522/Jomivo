import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';

abstract final class Gap {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32;

  /// Horizontal page margin.
  static const double page = 20;
}

abstract final class Corner {
  static const double sm = 12, md = 16, lg = 22;
}

abstract final class AppFonts {
  static const latin = 'Inter';
  static const bengali = 'HindSiliguri';
}

/// Inter draws Latin text and digits; Bengali falls through to Hind Siliguri.
TextTheme _textTheme(AppPalette p) {
  TextStyle t(double size, FontWeight w, {double height = 1.4, Color? color}) =>
      TextStyle(
        fontFamily: AppFonts.latin,
        fontFamilyFallback: const [AppFonts.bengali],
        fontSize: size,
        fontWeight: w,
        height: height,
        color: color ?? p.text,
        leadingDistribution: TextLeadingDistribution.even,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
  return TextTheme(
    displaySmall: t(34, FontWeight.w700, height: 1.25),
    headlineSmall: t(24, FontWeight.w700, height: 1.3),
    titleLarge: t(20, FontWeight.w600),
    titleMedium: t(16, FontWeight.w600),
    titleSmall: t(14, FontWeight.w600),
    bodyLarge: t(16, FontWeight.w400),
    bodyMedium: t(14, FontWeight.w400),
    bodySmall: t(12.5, FontWeight.w400, color: p.textMuted),
    labelLarge: t(15, FontWeight.w600),
    labelMedium: t(12.5, FontWeight.w500),
    labelSmall: t(11.5, FontWeight.w500, color: p.textMuted),
  );
}

ThemeData buildDarkTheme() {
  const p = AppPalette.dark;
  final texts = _textTheme(p);
  final scheme = const ColorScheme.dark().copyWith(
    primary: p.income,
    onPrimary: Colors.white,
    secondary: p.accent,
    onSecondary: p.background,
    error: p.expense,
    onError: p.background,
    surface: p.background,
    onSurface: p.text,
    onSurfaceVariant: p.textMuted,
    surfaceContainerLow: p.surface,
    surfaceContainer: p.surface,
    surfaceContainerHigh: p.surface,
    surfaceContainerHighest: p.surfaceHigh,
    outline: p.outline,
    outlineVariant: p.outline,
    secondaryContainer: p.surfaceHigh,
    onSecondaryContainer: p.text,
  );
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Corner.sm),
    borderSide: BorderSide(color: c, width: w),
  );
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Corner.md),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    fontFamily: AppFonts.latin,
    fontFamilyFallback: const [AppFonts.bengali],
    textTheme: texts,
    extensions: const [p],
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: texts.titleLarge,
      systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: p.background,
      ),
    ),
    dividerTheme: DividerThemeData(color: p.outline, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: p.surface,
      hintStyle: texts.bodyMedium!.copyWith(color: p.textMuted),
      labelStyle: texts.bodyMedium!.copyWith(color: p.textMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(p.outline),
      enabledBorder: border(p.outline),
      focusedBorder: border(p.income, 1.5),
      errorBorder: border(p.expense),
      focusedErrorBorder: border(p.expense, 1.5),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: texts.labelLarge,
        shape: rounded,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: p.text,
        side: BorderSide(color: p.outline),
        textStyle: texts.labelLarge,
        shape: rounded,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.accent,
        textStyle: texts.labelMedium,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: p.outline,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Corner.lg)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: texts.titleMedium,
      contentTextStyle: texts.bodyMedium!.copyWith(color: p.textMuted),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corner.lg),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.surfaceHigh,
      contentTextStyle: texts.bodyMedium,
      actionTextColor: p.accent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corner.sm),
      ),
    ),
  );
}
