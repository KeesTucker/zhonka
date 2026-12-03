import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';

/// Progress as a ring around a small label (progress.md, "Ring"): a section letter in a collapsed checklist.
/// `moss600` from 12 o'clock, the whole ring `successIcon` when done, the track alone when not started.
class HProgressRing extends StatelessWidget {
  final double value;
  final Widget child;
  final double size;
  final String? semanticLabel;

  const HProgressRing({
    super.key,
    required this.value,
    required this.child,
    this.size = HeroSpacing.s8 + HeroSpacing.s1,
    this.semanticLabel,
  });

  static const stroke = 3.0;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final v = value.clamp(0.0, 1.0);
    final done = v >= 1;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final labelColour = done ? hero.successText : (v == 0 ? hero.textMuted : hero.text);
    return Semantics(
      label: semanticLabel,
      value: '${(v * 100).round()}%',
      child: SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: v),
          duration: reduce ? Duration.zero : HeroMotion.leap,
          curve: HeroMotion.easeOut,
          builder: (context, t, label) => CustomPaint(painter: _RingPainter(t, hero), child: label),
          child: Center(
            child: DefaultTextStyle(
              style: HeroType.titleSm.copyWith(color: labelColour),
              // The label says it all; the letter inside would be read twice.
              child: ExcludeSemantics(excluding: semanticLabel != null, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final HeroPalette hero;
  const _RingPainter(this.value, this.hero);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(HProgressRing.stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = HProgressRing.stroke
      ..color = value >= 1 ? hero.successIcon : hero.track;
    canvas.drawOval(rect, track);
    if (value <= 0 || value >= 1) return;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = HProgressRing.stroke
      ..strokeCap = StrokeCap.round
      ..color = hero.moss600;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.hero != hero;
}
