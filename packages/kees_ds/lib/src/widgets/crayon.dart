import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';

/// The eight category hues (guidelines/colour.md: crayons are for categories, never meaning).
enum HCrayon {
  coral(HeroColors.crayonCoral100, HeroColors.crayonCoral200, HeroColors.crayonCoral500, HeroColors.crayonCoral700, HeroColors.crayonCoral900, HeroColors.crayonCoral800, HeroColors.crayonCoral300),
  orange(HeroColors.crayonOrange100, HeroColors.crayonOrange200, HeroColors.crayonOrange500, HeroColors.crayonOrange700, HeroColors.crayonOrange900, HeroColors.crayonOrange800, HeroColors.crayonOrange300),
  lime(HeroColors.crayonLime100, HeroColors.crayonLime200, HeroColors.crayonLime500, HeroColors.crayonLime700, HeroColors.crayonLime900, HeroColors.crayonLime800, HeroColors.crayonLime300),
  green(HeroColors.crayonGreen100, HeroColors.crayonGreen200, HeroColors.crayonGreen500, HeroColors.crayonGreen700, HeroColors.crayonGreen900, HeroColors.crayonGreen800, HeroColors.crayonGreen300),
  teal(HeroColors.crayonTeal100, HeroColors.crayonTeal200, HeroColors.crayonTeal500, HeroColors.crayonTeal700, HeroColors.crayonTeal900, HeroColors.crayonTeal800, HeroColors.crayonTeal300),
  blue(HeroColors.crayonBlue100, HeroColors.crayonBlue200, HeroColors.crayonBlue500, HeroColors.crayonBlue700, HeroColors.crayonBlue900, HeroColors.crayonBlue800, HeroColors.crayonBlue300),
  purple(HeroColors.crayonPurple100, HeroColors.crayonPurple200, HeroColors.crayonPurple500, HeroColors.crayonPurple700, HeroColors.crayonPurple900, HeroColors.crayonPurple800, HeroColors.crayonPurple300),
  pink(HeroColors.crayonPink100, HeroColors.crayonPink200, HeroColors.crayonPink500, HeroColors.crayonPink700, HeroColors.crayonPink900, HeroColors.crayonPink800, HeroColors.crayonPink300);

  /// The light steps: 100 tint, 200 border, 500 fill, 700 text. Widgets use [of] so dark mode gets the mirror.
  final Color c100;
  final Color c200;
  final Color c500;
  final Color c700;
  final Color _dark100;
  final Color _dark200;
  final Color _dark700;
  const HCrayon(this.c100, this.c200, this.c500, this.c700, this._dark100, this._dark200, this._dark700);

  /// This hue's steps in [palette]'s mode. Dark is the mirror (guidelines/colour.md, Dark mode): the 900 tint,
  /// an 800 border and 300 text, under the same names; 500 fills are the same in both.
  HCrayonSteps of(HeroPalette palette) =>
      palette.isDark ? HCrayonSteps(_dark100, _dark200, c500, _dark700) : HCrayonSteps(c100, c200, c500, c700);

  /// A stable hue for a name, so a person keeps their colour everywhere (avatar.md).
  static HCrayon forName(String name) {
    var h = 0;
    for (final unit in name.trim().toLowerCase().codeUnits) {
      h = (h * 31 + unit) & 0x7fffffff;
    }
    return HCrayon.values[h % HCrayon.values.length];
  }
}

/// One crayon's tint (`c100`), border (`c200`), fill (`c500`) and text (`c700`) steps for one mode.
class HCrayonSteps {
  final Color c100;
  final Color c200;
  final Color c500;
  final Color c700;
  const HCrayonSteps(this.c100, this.c200, this.c500, this.c700);
}

/// The fixed hue per section type (list-row.md, "Section header with an icon").
abstract final class HSectionHue {
  static const plan = HCrayon.teal;
  static const moments = HCrayon.purple;
  static const sessions = HCrayon.blue;
  static const files = HCrayon.orange;
  static const access = HCrayon.pink;
  static const outcomes = HCrayon.green;
  static const strategies = HCrayon.lime;
  static const about = HCrayon.coral;
}
