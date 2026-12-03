import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'crayon.dart';

/// Avatar sizes (avatar.md). Callers may pass any size; these are the spec's.
abstract final class HAvatarSize {
  static const sm = HeroSpacing.s6;
  static const md = HeroSpacing.s8;
  static const lg = HeroSpacing.s10;
  static const xl = HeroSpacing.s12;
}

/// A person or school: photo first, initials on the name's crayon as the fallback (avatar.md).
class HAvatar extends StatelessWidget {
  final String? name;

  /// The photo, already resolved by the app (for example its media image widget). It covers the initials.
  final Widget? photo;
  final double size;

  /// White ring around the avatar (on the orbit banner, on overlapping stacks).
  final double ring;

  /// True when the name is shown beside it, so screen readers skip it.
  final bool decorative;

  const HAvatar({super.key, this.name, this.photo, this.size = HAvatarSize.md, this.ring = 0, this.decorative = true});

  String get initials {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  TextStyle get _textStyle {
    final base = size >= HAvatarSize.xl ? HeroType.textBase : (size >= HAvatarSize.lg ? HeroType.textSm : HeroType.textXs);
    return base.copyWith(fontWeight: FontWeight.w600, height: 1);
  }

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final hue = HCrayon.forName(name ?? '');
    final text = initials;
    Widget face = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: text.isEmpty ? hero.surfaceHover : hue.of(hero).c100, shape: BoxShape.circle),
      alignment: Alignment.center,
      // Below 24 there is no room for two letters at the 12 floor, so small avatars show a glyph.
      child: text.isEmpty || size < HAvatarSize.sm
          ? Icon(PhosphorIconsRegular.user, size: size * 0.55, color: hero.textMuted)
          : Text(text, style: _textStyle.copyWith(color: hue.of(hero).c700)),
    );
    if (photo != null) {
      face = Stack(children: [face, Positioned.fill(child: ClipOval(child: photo!))]);
    }
    if (ring > 0) {
      face = Container(
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: hero.bg, width: ring)),
        child: face,
      );
    }
    return Semantics(
      image: !decorative,
      label: decorative ? null : name,
      excludeSemantics: true,
      child: SizedBox.square(dimension: size + ring * 2, child: face),
    );
  }
}

/// "Someone goes here": a note with no pupil yet (avatar.md, "Unassigned").
class HAvatarUnassigned extends StatelessWidget {
  final double size;
  const HAvatarUnassigned({super.key, this.size = HAvatarSize.md});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return Semantics(
      label: 'No pupil chosen',
      child: CustomPaint(
        painter: _DashedRing(hero),
        child: SizedBox.square(
          dimension: size,
          child: Center(child: Icon(PhosphorIconsRegular.userPlus, size: size / 2, color: hero.textMuted)),
        ),
      ),
    );
  }
}

class _DashedRing extends CustomPainter {
  // avatar.md: 1.5px dashed ring.
  static const double _stroke = 1.5;
  final HeroPalette hero;
  const _DashedRing(this.hero);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, r, Paint()..color = hero.surface);
    final paint = Paint()
      ..color = hero.borderControl
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    final dashes = (r * 2 * math.pi / 6).floor();
    final sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r - _stroke / 2), i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRing oldDelegate) => oldDelegate.hero != hero;
}

/// Overlapping avatars collapsing to `+n` past [max].
class HAvatarStack extends StatelessWidget {
  final List<String> names;
  final double size;
  final int max;
  const HAvatarStack({super.key, required this.names, this.size = HAvatarSize.sm, this.max = 3});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    if (names.isEmpty) return const SizedBox.shrink();
    final shown = names.take(max).toList();
    final overflow = names.length - shown.length;
    final step = size * 0.7;
    final count = shown.length + (overflow > 0 ? 1 : 0);
    return SizedBox(
      height: size + 3,
      width: size + 3 + (count - 1) * step,
      child: Stack(children: [
        for (var i = 0; i < shown.length; i++) Positioned(left: i * step, child: HAvatar(name: shown[i], size: size, ring: 1.5)),
        if (overflow > 0)
          Positioned(
            left: shown.length * step,
            child: Container(
              width: size + 3,
              height: size + 3,
              decoration: BoxDecoration(color: hero.surfaceHover, shape: BoxShape.circle, border: Border.all(color: hero.bg, width: 1.5)),
              alignment: Alignment.center,
              child: Text('+$overflow', style: HeroType.textXs.copyWith(color: hero.textMuted, fontWeight: FontWeight.w600, height: 1)),
            ),
          ),
      ]),
    );
  }
}
