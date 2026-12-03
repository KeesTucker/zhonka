import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'crayon.dart';
import 'press.dart';

/// The app card (card.md): `surface` with a 1px white rim at `r2xl`, everywhere. No shadow.
class HCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// Selected (card.md "Interactive"): `surfaceSelected` and a `moss600` ring.
  final bool selected;

  const HCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(HeroSpacing.s4),
    this.onTap,
    this.semanticLabel,
    this.selected = false,
  });

  /// The card surface in [hero]'s mode.
  static BoxDecoration decoration(HeroPalette hero, {bool selected = false, bool pressed = false}) => BoxDecoration(
    color: selected ? hero.surfaceSelected : (pressed ? hero.surfaceHover : hero.surface),
    borderRadius: BorderRadius.circular(HeroRadius.r2xl),
    border: Border.all(color: selected ? hero.moss600 : hero.bg),
  );

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    if (onTap == null) {
      return Container(decoration: decoration(hero, selected: selected), padding: padding, child: child);
    }
    return HPressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      selected: selected,
      builder: (context, s) => AnimatedContainer(
        duration: HeroMotion.dash,
        decoration: decoration(hero, selected: selected, pressed: s.pressed || s.hovered).copyWith(
          boxShadow: s.focused ? heroFocusRing(hero.bg, hero.focusRing) : null,
        ),
        padding: padding,
        child: child,
      ),
    );
  }
}

/// A nested surface inside a card (card.md): `rXl`, no border, a tint.
class HInset extends StatelessWidget {
  final Widget child;
  /// Defaults to `bg`.
  final Color? color;
  final EdgeInsetsGeometry padding;
  const HInset({super.key, required this.child, this.color, this.padding = const EdgeInsets.all(HeroSpacing.s3)});

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(color: color ?? HeroTheme.of(context).bg, borderRadius: BorderRadius.circular(HeroRadius.rXl)),
    child: child,
  );
}

/// The 28 icon tile of a section header (list-row.md): crayon 100 tint, glyph in the crayon 700.
class HIconTile extends StatelessWidget {
  final IconData icon;
  final HCrayon hue;
  final double size;
  final double iconSize;
  final double radius;

  const HIconTile({super.key, required this.icon, required this.hue, this.size = HeroSpacing.s6 + HeroSpacing.s1, this.iconSize = HeroIconSize.sm, this.radius = HeroRadius.rLg});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: hue.of(hero).c100, borderRadius: BorderRadius.circular(radius)),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: hue.of(hero).c700),
    );
  }
}

/// The section header: icon tile top left, title, actions on the right (list-row.md).
/// It is the first row inside the section's card, never above it.
class HSectionHeader extends StatelessWidget {
  final IconData icon;
  final HCrayon hue;
  final String title;

  /// A count after a middle dot ("Outcomes · 1").
  final String? count;
  final List<Widget> actions;

  const HSectionHeader({super.key, required this.icon, required this.hue, required this.title, this.count, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return Semantics(
      header: true,
      child: Row(
        children: [
          HIconTile(icon: icon, hue: hue),
          const SizedBox(width: HeroSpacing.s2),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: title),
                if (count != null) TextSpan(text: ' · $count', style: TextStyle(color: hero.textMuted)),
              ]),
              style: HeroType.titleBase.copyWith(color: hero.text),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// A section card: the header as its first row, then the section's content (card.md, "Section card").
class HSectionCard extends StatelessWidget {
  final HSectionHeader header;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const HSectionCard({super.key, required this.header, required this.child, this.padding = const EdgeInsets.all(HeroSpacing.s4)});

  @override
  Widget build(BuildContext context) => HCard(
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [header, const SizedBox(height: HeroSpacing.s3), child],
    ),
  );
}
