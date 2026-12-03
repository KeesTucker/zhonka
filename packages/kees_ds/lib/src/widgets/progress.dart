import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';

enum HProgressSize { sm, md, lg }

/// How much of a known amount is done (progress.md). In progress is bark (a brand moment), complete is success.
class HProgress extends StatelessWidget {
  final double value;
  final HProgressSize size;
  final String? label;
  final String? valueLabel;
  final String? semanticLabel;

  const HProgress({super.key, required this.value, this.size = HProgressSize.md, this.label, this.valueLabel, this.semanticLabel});

  double get _height => switch (size) {
    HProgressSize.sm => HeroSpacing.s1,
    HProgressSize.md => HeroSpacing.s2,
    HProgressSize.lg => HeroSpacing.s3,
  };

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final v = value.clamp(0.0, 1.0);
    final fill = v >= 1 ? hero.successIcon : hero.bark400;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(HeroRadius.rFull),
      child: Container(
        height: _height,
        color: hero.track,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: v),
          duration: reduce ? Duration.zero : HeroMotion.leap,
          curve: HeroMotion.easeOut,
          builder: (context, t, _) => FractionallySizedBox(widthFactor: t, heightFactor: 1, child: ColoredBox(color: fill)),
        ),
      ),
    );
    return Semantics(
      label: label ?? semanticLabel,
      value: valueLabel ?? '${(v * 100).round()}%',
      child: label == null && valueLabel == null
          ? bar
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                if (label != null) Expanded(child: Text(label!, style: HeroType.textXs.copyWith(color: hero.textMuted))),
                if (valueLabel != null) Text(valueLabel!, style: HeroType.textXs.copyWith(color: hero.textMuted, fontFeatures: const [FontFeature.tabularFigures()])),
              ]),
              const SizedBox(height: HeroSpacing.s1),
              bar,
            ]),
    );
  }
}

/// A small turning glyph for work in flight (banner.md: `CircleNotch`, rotating; still under reduced motion).
class HSpinner extends StatefulWidget {
  final double size;
  /// Defaults to `moss600` (its dark mirror in dark mode).
  final Color? color;
  final bool spinning;
  const HSpinner({super.key, this.size = HeroIconSize.md, this.color, this.spinning = true});

  @override
  State<HSpinner> createState() => _HSpinnerState();
}

class _HSpinnerState extends State<HSpinner> with SingleTickerProviderStateMixin {
  // One turn a second, as the web spinner (button.md, "Loading").
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(HSpinner old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.spinning && !reduce) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _c,
    child: Icon(PhosphorIconsBold.circleNotch, size: widget.size, color: widget.color ?? HeroTheme.of(context).moss600),
  );
}
