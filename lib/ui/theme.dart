import 'package:flutter/material.dart';
import 'package:kees_ds/kees_ds.dart';

import '../domain/models.dart';

/// App styling on kees-ds. Screens use `HeroColors`, `HeroSpacing`, `HeroType` and the `H*` widgets directly;
/// this file only holds what kees-ds leaves to the app: list colours, gaps and the Material theme for the
/// Material widgets kees-ds has no Flutter version of (app bar, date and time pickers, refresh indicator).

/// Lists are categories, so they take crayons. [ListColour] names match the crayons one to one.
extension ListColourCrayon on ListColour {
  HCrayon get crayon => HCrayon.values.byName(name);
}

/// onCrayonFill is for icons on a crayon's `c500` fill. That fill is the same in both modes, so the icon stays
/// light too; `textOnPrimary` would turn dark in dark mode.
const onCrayonFill = HeroColors.chalk50;

abstract final class Gap {
  static const s1 = SizedBox(width: HeroSpacing.s1, height: HeroSpacing.s1);
  static const s2 = SizedBox(width: HeroSpacing.s2, height: HeroSpacing.s2);
  static const s3 = SizedBox(width: HeroSpacing.s3, height: HeroSpacing.s3);
  static const s4 = SizedBox(width: HeroSpacing.s4, height: HeroSpacing.s4);
  static const s6 = SizedBox(width: HeroSpacing.s6, height: HeroSpacing.s6);
}

extension TextStyleX on TextStyle {
  TextStyle get tabular => copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  TextStyle c(Color color) => copyWith(color: color);
}

/// The Material theme for [hero]'s mode, for the Material widgets kees-ds has no Flutter version of.
ThemeData buildTheme(HeroPalette hero) {
  final scheme = (hero.isDark ? ColorScheme.dark : ColorScheme.light)(
    primary: hero.primary,
    onPrimary: hero.textOnPrimary,
    primaryContainer: hero.surfaceSelected,
    onPrimaryContainer: hero.moss800,
    secondary: hero.primary,
    onSecondary: hero.textOnPrimary,
    surface: hero.bg,
    onSurface: hero.text,
    onSurfaceVariant: hero.textMuted,
    surfaceContainerHighest: hero.surfaceHover,
    outline: hero.borderControl,
    outlineVariant: hero.border,
    error: hero.dangerIcon,
    onError: hero.isDark ? HeroColors.redpen950 : hero.textInverse,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: hero.bg,
    splashFactory: NoSplash.splashFactory,
    iconTheme: IconThemeData(color: hero.text, size: HeroIconSize.lg),
    appBarTheme: AppBarTheme(
      backgroundColor: hero.bg,
      foregroundColor: hero.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: HeroType.titleXl.c(hero.text),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: hero.moss600, refreshBackgroundColor: hero.surface),
    textSelectionTheme: TextSelectionThemeData(cursorColor: hero.moss600),
    dividerColor: hero.border,
  );
}
