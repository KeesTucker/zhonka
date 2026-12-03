import 'package:flutter/widgets.dart';

import 'hero_tokens.dart';

/// Light or dark mode for every H* widget below it (guidelines/colour.md, Dark mode).
///
/// Widgets read their colours, shadows and opacities from [HeroTheme.of], which is
/// [HeroPalette.light] when there is no HeroTheme above them, so an app without one
/// stays light. Put it above the app (around `MaterialApp`) so dialogs, sheets and
/// toasts, which open in the app's overlay, get the same mode:
///
/// ```dart
/// HeroTheme(palette: dark ? HeroPalette.dark : HeroPalette.light, child: MaterialApp(...))
/// ```
class HeroTheme extends InheritedWidget {
  final HeroPalette palette;

  const HeroTheme({super.key, required this.palette, required super.child});

  /// The palette for [context]: the nearest HeroTheme's, else light.
  static HeroPalette of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HeroTheme>()?.palette ?? HeroPalette.light;

  @override
  bool updateShouldNotify(HeroTheme oldWidget) => oldWidget.palette != palette;
}
