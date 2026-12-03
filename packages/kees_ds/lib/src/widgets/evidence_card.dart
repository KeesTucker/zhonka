import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'press.dart';

/// How the evidence went, which colours the card's edge (evidence-card.md).
enum HEvidenceTone { positive, negative, neutral, none }

/// One piece of captured evidence, as it was captured (evidence-card.md): the photo of the notes or the words as
/// written, the meta line, a coloured edge. Pass the raw words, not a tidy rewrite.
class HEvidenceCard extends StatelessWidget {
  final String meta;
  final String text;
  final HEvidenceTone tone;

  /// The first photo: any widget, clipped and sized by the card. Null when there is none.
  final Widget? image;

  /// Photos after the first, shown as "+N" on the thumbnail.
  final int extraImages;

  /// How it was captured, when there is no photo: "Typed", "Voice note".
  final String? source;

  /// Already chosen for the current target: ring, wash and a check.
  final bool added;

  /// Shows the drag handle; set when the card sits in an HDraggable.
  final bool draggable;

  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final bool compact;
  final int maxLines;
  final String? semanticLabel;

  const HEvidenceCard({
    super.key,
    required this.meta,
    required this.text,
    this.tone = HEvidenceTone.neutral,
    this.image,
    this.extraImages = 0,
    this.source,
    this.added = false,
    this.draggable = false,
    this.onTap,
    this.onRemove,
    this.compact = false,
    this.maxLines = 3,
    this.semanticLabel,
  });

  /// The tone's edge colour in [hero]'s mode.
  static Color edgeOf(HEvidenceTone tone, HeroPalette hero) => switch (tone) {
    HEvidenceTone.positive => hero.tick400,
    HEvidenceTone.negative => hero.redpen200,
    HEvidenceTone.neutral => hero.borderStrong,
    HEvidenceTone.none => const Color(0x00000000),
  };

  double get _thumb => compact ? HeroSpacing.s12 : HeroSpacing.s12 + HeroSpacing.s2;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final pad = compact ? HeroSpacing.s2 + 2 : HeroSpacing.s3;
    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (tone != HEvidenceTone.none) ...[
          Container(
            width: 3,
            height: _thumb,
            decoration: BoxDecoration(color: edgeOf(tone, hero), borderRadius: BorderRadius.circular(HeroRadius.rFull)),
          ),
          const SizedBox(width: HeroSpacing.s2 + 2),
        ],
        if (image != null) ...[
          _Thumb(size: _thumb, extra: extraImages, child: image!),
          const SizedBox(width: HeroSpacing.s2 + 2),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HeroType.textXs.copyWith(color: hero.textSubtle),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                maxLines: compact ? 2 : maxLines,
                overflow: TextOverflow.ellipsis,
                style: HeroType.textSm.copyWith(color: hero.text),
              ),
              if (image == null && source != null) ...[
                const SizedBox(height: 2),
                Text(source!, style: HeroType.textXs.copyWith(color: hero.textSubtle)),
              ],
            ],
          ),
        ),
        const SizedBox(width: HeroSpacing.s2),
        _Trailing(added: added, draggable: draggable, onRemove: onRemove),
      ],
    );

    Widget surface(bool hot) => AnimatedContainer(
      duration: HeroMotion.dash,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: added ? hero.surfaceSelected : (hot ? hero.surfaceHover : hero.bg),
        borderRadius: BorderRadius.circular(HeroRadius.r2xl),
        border: Border.all(color: added ? hero.moss600 : hero.border),
      ),
      child: body,
    );

    if (onTap == null) {
      return Semantics(label: semanticLabel, selected: added, child: surface(false));
    }
    return HPressable(
      onTap: onTap,
      selected: added,
      semanticLabel: semanticLabel ?? '$meta. $text',
      builder: (context, s) => surface(s.pressed || s.hovered),
    );
  }
}

class _Thumb extends StatelessWidget {
  final double size;
  final int extra;
  final Widget child;
  const _Thumb({required this.size, required this.extra, required this.child});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return SizedBox.square(
      dimension: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(HeroRadius.rLg),
        child: Stack(
          fit: StackFit.expand,
          children: [
            child,
            if (extra > 0)
              Positioned(
                right: HeroSpacing.s1,
                bottom: HeroSpacing.s1,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s1 + 2),
                  decoration: BoxDecoration(
                    color: hero.surfaceInverse,
                    borderRadius: BorderRadius.circular(HeroRadius.rFull),
                  ),
                  child: Text('+$extra', style: HeroType.titleXs.copyWith(color: hero.textInverse)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Trailing extends StatelessWidget {
  final bool added;
  final bool draggable;
  final VoidCallback? onRemove;
  const _Trailing({required this.added, required this.draggable, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    if (onRemove != null) {
      return HPressable(
        onTap: onRemove,
        semanticLabel: 'Remove',
        builder: (context, s) => SizedBox.square(
          dimension: HeroSpacing.s6,
          child: Icon(PhosphorIconsRegular.x, size: HeroIconSize.sm, color: hero.textMuted),
        ),
      );
    }
    if (added) {
      return Container(
        width: HeroSpacing.s5,
        height: HeroSpacing.s5,
        decoration: BoxDecoration(color: hero.moss600, shape: BoxShape.circle),
        child: Icon(PhosphorIconsBold.check, size: HeroSpacing.s3, color: hero.textOnPrimary),
      );
    }
    if (draggable) {
      return Icon(PhosphorIconsRegular.dotsSixVertical, size: HeroIconSize.sm, color: hero.textSubtle);
    }
    return const SizedBox.shrink();
  }
}

/// Just the photo, or a quote mark on `surface` when there is none (words that small are noise), in a 40 square with a 2 `bg` rim: for
/// stacking in a banner ("3 moments") (evidence-card.md, "Thumb").
class HEvidenceThumb extends StatelessWidget {
  final Widget? image;
  final String text;
  final double size;
  const HEvidenceThumb({super.key, this.image, required this.text, this.size = HeroSpacing.s10});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: hero.bg, borderRadius: BorderRadius.circular(HeroRadius.rLg)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(HeroRadius.rMd),
        child: image ??
            Container(
              color: hero.surface,
              alignment: Alignment.center,
              child: Icon(PhosphorIconsRegular.quotes, size: HeroIconSize.sm, color: hero.textSubtle),
            ),
      ),
    );
  }
}
