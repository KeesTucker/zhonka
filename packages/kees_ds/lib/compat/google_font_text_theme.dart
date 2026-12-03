import 'package:flutter/material.dart';

/// textThemeWithGoogleFont applies a GoogleFonts style function to every slot
/// of [base]. google_fonts 9 builds its own `*TextTheme` helpers on
/// material_ui's TextTheme, which Flutter's ThemeData won't accept.
TextTheme textThemeWithGoogleFont(
  TextTheme base,
  TextStyle Function({TextStyle? textStyle}) applyFont,
) {
  return TextTheme(
    displayLarge: applyFont(textStyle: base.displayLarge),
    displayMedium: applyFont(textStyle: base.displayMedium),
    displaySmall: applyFont(textStyle: base.displaySmall),
    headlineLarge: applyFont(textStyle: base.headlineLarge),
    headlineMedium: applyFont(textStyle: base.headlineMedium),
    headlineSmall: applyFont(textStyle: base.headlineSmall),
    titleLarge: applyFont(textStyle: base.titleLarge),
    titleMedium: applyFont(textStyle: base.titleMedium),
    titleSmall: applyFont(textStyle: base.titleSmall),
    bodyLarge: applyFont(textStyle: base.bodyLarge),
    bodyMedium: applyFont(textStyle: base.bodyMedium),
    bodySmall: applyFont(textStyle: base.bodySmall),
    labelLarge: applyFont(textStyle: base.labelLarge),
    labelMedium: applyFont(textStyle: base.labelMedium),
    labelSmall: applyFont(textStyle: base.labelSmall),
  );
}
