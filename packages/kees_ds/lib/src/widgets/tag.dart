import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'avatar.dart';
import 'crayon.dart';

/// A category label (tag.md): crayon 100 fill, 200 border, 700 label; or neutral.
class HTag extends StatelessWidget {
  final String label;
  final HCrayon? hue;
  final IconData? icon;
  const HTag({super.key, required this.label, this.hue, this.icon});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final fg = hue?.of(hero).c700 ?? hero.textMuted;
    return Container(
      height: HeroSpacing.s6,
      padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s2),
      decoration: BoxDecoration(
        color: hue?.of(hero).c100 ?? hero.surfaceHover,
        borderRadius: BorderRadius.circular(HeroRadius.rFull),
        border: hue == null ? null : Border.all(color: hue!.of(hero).c200),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: HeroIconSize.sm, color: fg), const SizedBox(width: HeroSpacing.s1)],
        Text(label, style: HeroType.textXs.copyWith(color: fg, fontWeight: FontWeight.w500, height: 1)),
      ]),
    );
  }
}

/// Tags that wrap, 4 apart (tag.md).
class HTagGroup extends StatelessWidget {
  final List<Widget> tags;
  final String? semanticLabel;
  const HTagGroup({super.key, required this.tags, this.semanticLabel});

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    child: Wrap(spacing: HeroSpacing.s1, runSpacing: HeroSpacing.s1, children: tags),
  );
}

/// A staff member as a pill (tag.md, "Person tag"): avatar then name, neutral.
/// A missing name never renders an empty pill: it reads "Unknown staff".
class HPersonTag extends StatelessWidget {
  final String? name;
  final Widget? photo;
  const HPersonTag({super.key, this.name, this.photo});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final shown = (name == null || name!.trim().isEmpty) ? 'Unknown staff' : name!;
    return Container(
      height: HeroSpacing.s6 + HeroSpacing.s1,
      padding: const EdgeInsets.only(left: 2, right: HeroSpacing.s2 + 2),
      decoration: BoxDecoration(color: hero.surfaceHover, borderRadius: BorderRadius.circular(HeroRadius.rFull)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        HAvatar(name: name, photo: photo, size: HAvatarSize.sm),
        const SizedBox(width: HeroSpacing.s2 - 2),
        Flexible(child: Text(shown, maxLines: 1, overflow: TextOverflow.ellipsis, style: HeroType.textSmStrong.copyWith(color: hero.text))),
      ]),
    );
  }
}

enum HBadgeTone { neutral, info, success, warning, danger, ai }

/// A short status or count (badge.md): 20 tall pill, `textXs` medium, the tone's status set.
class HBadge extends StatelessWidget {
  final String label;
  final HBadgeTone tone;
  final IconData? icon;
  const HBadge({super.key, required this.label, this.tone = HBadgeTone.neutral, this.icon});

  (Color, Color) _colors(HeroPalette hero) => switch (tone) {
    HBadgeTone.neutral => (hero.surfaceHover, hero.textMuted),
    HBadgeTone.info => (hero.infoBg, hero.infoText),
    HBadgeTone.success => (hero.successBg, hero.successText),
    HBadgeTone.warning => (hero.warningBg, hero.warningText),
    HBadgeTone.danger => (hero.dangerBg, hero.dangerText),
    HBadgeTone.ai => (hero.surfaceAi, hero.bark700),
  };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _colors(HeroTheme.of(context));
    return Container(
      height: HeroSpacing.s5,
      padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(HeroRadius.rFull)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: HeroFontSize.tXs, color: fg), const SizedBox(width: HeroSpacing.s1)],
        Text(label, style: HeroType.textXs.copyWith(color: fg, fontWeight: FontWeight.w500, height: 1, fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
  }
}

/// The ai sparkle used on generative surfaces (badges, panels).
const IconData kHeroAiIcon = PhosphorIconsFill.sparkle;
