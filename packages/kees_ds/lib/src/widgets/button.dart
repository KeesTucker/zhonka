import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator;
import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'press.dart';

/// Button variants (button.md). In the app, [primary] is pseudo-glass.
enum HButtonVariant { primary, secondary, outline, ghost, accent, danger, inverse }

/// App sizes (button.md, "App sizes"): every size is at least 44 tall.
enum HButtonSize { sm, md, lg }

/// The pseudo-glass edge: the face is inset this far from the top and bottom of the edge gradient (button.md).
const double _glassEdge = 1.5;

/// The one button for the app (button.md).
///
/// An [onPressed] that returns a Future shows loading until it completes, so
/// callers never juggle a flag (kept from the SEN app). A null [onPressed] disables.
class HButton extends StatefulWidget {
  final Widget child;
  final FutureOr<void> Function()? onPressed;
  final HButtonVariant variant;
  final HButtonSize size;
  final IconData? icon;
  final IconData? iconEnd;
  final bool? loading;
  final String? loadingLabel;
  final bool expand;
  final String? semanticLabel;

  const HButton({
    super.key,
    required this.child,
    this.onPressed,
    this.variant = HButtonVariant.primary,
    this.size = HButtonSize.md,
    this.icon,
    this.iconEnd,
    this.loading,
    this.loadingLabel,
    this.expand = false,
    this.semanticLabel,
  });

  @override
  State<HButton> createState() => _HButtonState();
}

class _HButtonState extends State<HButton> {
  bool _busy = false;

  bool get _loading => widget.loading ?? _busy;
  bool get _enabled => widget.onPressed != null;

  Future<void> _tap() async {
    if (!_enabled || _loading) return;
    final result = widget.onPressed!();
    if (result is Future) {
      setState(() => _busy = true);
      try {
        await result;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final metrics = _Metrics.of(widget.size);
    return HPressable(
      onTap: _enabled ? _tap : null,
      semanticLabel: widget.semanticLabel,
      builder: (context, s) {
        final hero = HeroTheme.of(context);
        final palette = _Palette.of(hero, widget.variant, enabled: _enabled, hovered: s.hovered, pressed: s.pressed);
        final label = _loading && widget.loadingLabel != null ? Text(widget.loadingLabel!) : widget.child;
        final content = Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_loading)
              Padding(
                padding: const EdgeInsets.only(right: HeroSpacing.s2),
                child: SizedBox.square(
                  dimension: metrics.icon,
                  child: CupertinoActivityIndicator(color: palette.label, radius: metrics.icon / 2.6),
                ),
              )
            else if (widget.icon != null)
              Padding(
                padding: const EdgeInsets.only(right: HeroSpacing.s2),
                child: Icon(widget.icon, size: metrics.icon, color: palette.label),
              ),
            Flexible(
              child: DefaultTextStyle(
                style: metrics.label.copyWith(color: palette.label),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                child: label,
              ),
            ),
            if (widget.iconEnd != null)
              Padding(
                padding: const EdgeInsets.only(left: HeroSpacing.s2),
                child: Icon(widget.iconEnd, size: metrics.icon, color: palette.label),
              ),
          ],
        );

        final radius = BorderRadius.circular(HeroRadius.rButton);
        final focus = s.focused ? heroFocusRing(hero.bg, hero.focusRing) : const <BoxShadow>[];
        final Widget face;
        if (palette.glass) {
          // Two rounded boxes: the outer holds the edge gradient, the face sits inside it,
          // inset top and bottom only (button.md, pseudo-glass).
          face = AnimatedContainer(
            duration: HeroMotion.dash,
            curve: HeroMotion.easeStandard,
            constraints: const BoxConstraints(minHeight: HeroSpacing.targetMin, minWidth: HeroSpacing.targetMin),
            padding: const EdgeInsets.symmetric(vertical: _glassEdge),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                // Light still comes from above in dark, so the edge does not mirror (button.md, Dark mode).
                colors: [hero.glassEdgeTop, hero.glassEdgeBottom],
              ),
              boxShadow: [
                if (!s.pressed)
                  BoxShadow(
                    color: hero.isDark ? hero.shadow.withValues(alpha: _darkLiftAlpha) : hero.moss600.withValues(alpha: _liftAlpha),
                    offset: const Offset(0, HeroSpacing.s2 - 2),
                    blurRadius: HeroSpacing.s4,
                    spreadRadius: -2,
                  ),
                ...focus,
              ],
            ),
            child: AnimatedContainer(
              duration: HeroMotion.dash,
              curve: HeroMotion.easeStandard,
              padding: metrics.padding - const EdgeInsets.symmetric(vertical: _glassEdge),
              decoration: BoxDecoration(
                color: palette.fill,
                borderRadius: BorderRadius.circular(HeroRadius.rButton - _glassEdge),
              ),
              child: content,
            ),
          );
        } else {
          face = AnimatedContainer(
            duration: HeroMotion.dash,
            curve: HeroMotion.easeStandard,
            constraints: const BoxConstraints(minHeight: HeroSpacing.targetMin, minWidth: HeroSpacing.targetMin),
            padding: metrics.padding,
            decoration: BoxDecoration(
              color: palette.fill,
              borderRadius: radius,
              border: palette.border == null ? null : Border.all(color: palette.border!),
              boxShadow: focus,
            ),
            child: content,
          );
        }
        final sized = widget.expand ? SizedBox(width: double.infinity, child: face) : face;
        return Opacity(opacity: palette.dim ? hero.opacityDisabled : 1, child: sized);
      },
    );
  }
}

/// The pseudo-glass lift: `moss600` at 30% (button.md). Not a token: the spec states it as part of the glass.
const double _liftAlpha = 0.3;

/// In dark the lift is `shadow` at 60% (button.md, Dark mode): a moss lift would glow on a dark page.
const double _darkLiftAlpha = 0.6;

class _Palette {
  final Color? fill;
  final Color? border;
  final Color label;
  final bool glass;
  final bool dim;
  const _Palette({this.fill, this.border, required this.label, this.glass = false, this.dim = false});

  /// Dark mode follows button.md, Dark mode: hue steps come from [hero] (mirrored), labels on the lighter
  /// fills go dark, and inverse (it sits on surface-inverse) and accent (a brand moment) are the same in both.
  static _Palette of(HeroPalette hero, HButtonVariant v, {required bool enabled, required bool hovered, required bool pressed}) {
    Color? step(Color? rest, Color? hover, Color? press) => pressed ? press : (hovered ? hover : rest);
    switch (v) {
      case HButtonVariant.primary:
        // Disabled primary: chalk200 face, chalk500 label (the Polish boards); chalk100 vanished on the chalk100 sheet.
        if (!enabled) return _Palette(fill: hero.surfacePressed, label: hero.textSubtle);
        return _Palette(fill: step(hero.primary, hero.primaryHover, hero.primaryPressed), label: hero.textOnPrimary, glass: true);
      case HButtonVariant.secondary:
        return _Palette(fill: step(hero.surface, hero.surfaceHover, hero.surfacePressed), border: hero.bg, label: hero.text, dim: !enabled);
      case HButtonVariant.outline:
        return _Palette(
          // Light hovers to surface and presses to surface-hover; dark goes lighter (button.md, Dark mode).
          fill: step(hero.bg, hero.isDark ? hero.surfaceHover : hero.surface, hero.isDark ? hero.surfacePressed : hero.surfaceHover),
          border: (hovered || pressed) ? hero.borderHover : hero.borderStrong,
          label: hero.text,
          dim: !enabled,
        );
      case HButtonVariant.ghost:
        return _Palette(fill: step(null, hero.moss50, hero.moss100), label: hero.moss700, dim: !enabled);
      case HButtonVariant.accent:
        return _Palette(fill: step(hero.bark400, hero.bark500, hero.bark600), label: hero.ink, dim: !enabled);
      case HButtonVariant.danger:
        return _Palette(fill: step(hero.redpen600, hero.redpen700, hero.redpen800), label: hero.isDark ? HeroColors.redpen950 : hero.textInverse, dim: !enabled);
      case HButtonVariant.inverse:
        return _Palette(fill: step(null, HeroColors.moss700, HeroColors.moss800), label: HeroColors.textInverse, dim: !enabled);
    }
  }
}

class _Metrics {
  final EdgeInsets padding;
  final double icon;
  final TextStyle label;
  const _Metrics(this.padding, this.icon, this.label);

  // App sizes (button.md). The spec's 18 icon at md has no token; md uses HeroIconSize.md (logged as Missing).
  static _Metrics of(HButtonSize s) => switch (s) {
    HButtonSize.sm => const _Metrics(EdgeInsets.symmetric(horizontal: HeroSpacing.s4, vertical: HeroSpacing.s2), HeroIconSize.sm, HeroType.textSmStrong),
    HButtonSize.md => const _Metrics(EdgeInsets.symmetric(horizontal: HeroSpacing.s5, vertical: HeroSpacing.s3), HeroIconSize.md, HeroType.textBaseStrong),
    HButtonSize.lg => const _Metrics(EdgeInsets.symmetric(horizontal: HeroSpacing.s6, vertical: HeroSpacing.s4), HeroIconSize.md, HeroType.textBaseStrong),
  };
}

enum HIconButtonShape { rounded, circle }

/// A square (or round) icon-only button (button.md). [label] is required for screen readers.
class HIconButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final HButtonVariant variant;
  final HButtonSize size;
  final HIconButtonShape shape;

  /// A dot (true) or a count, `redpen-600`.
  final Object? indicator;

  /// Shows a selected ring, used while a popover anchored to it is open.
  final bool selected;

  const HIconButton({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.variant = HButtonVariant.ghost,
    this.size = HButtonSize.md,
    this.shape = HIconButtonShape.rounded,
    this.indicator,
    this.selected = false,
  });

  double get _side => switch (size) {
    HButtonSize.sm => HeroSpacing.s8 + HeroSpacing.s1,
    HButtonSize.md => HeroSpacing.targetMin,
    HButtonSize.lg => HeroSpacing.s12 + HeroSpacing.s1,
  };

  @override
  Widget build(BuildContext context) {
    return HPressable(
      onTap: onPressed,
      semanticLabel: label,
      builder: (context, s) {
        final hero = HeroTheme.of(context);
        final p = _Palette.of(hero, variant == HButtonVariant.primary ? HButtonVariant.secondary : variant, enabled: onPressed != null, hovered: s.hovered, pressed: s.pressed);
        final shape = this.shape == HIconButtonShape.circle ? BoxShape.circle : BoxShape.rectangle;
        final box = AnimatedContainer(
          duration: HeroMotion.dash,
          width: _side,
          height: _side,
          decoration: BoxDecoration(
            color: selected ? hero.surfaceSelected : p.fill,
            shape: shape,
            borderRadius: shape == BoxShape.circle ? null : BorderRadius.circular(HeroRadius.rButton),
            border: selected
                ? Border.all(color: hero.moss600)
                : (p.border == null ? null : Border.all(color: p.border!)),
            boxShadow: s.focused ? heroFocusRing(hero.bg, hero.focusRing) : null,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: size == HButtonSize.lg ? HeroIconSize.lg : HeroIconSize.md, color: variant == HButtonVariant.ghost ? hero.text : p.label),
        );
        // Small icon buttons keep their look and pad the target to 44 (button.md, "Hit area").
        final target = SizedBox.square(
          dimension: _side < HeroSpacing.targetMin ? HeroSpacing.targetMin : _side,
          child: Center(child: box),
        );
        final withIndicator = indicator == null
            ? target
            : Stack(clipBehavior: Clip.none, children: [target, Positioned(top: 0, right: 0, child: _Indicator(indicator!))]);
        return Opacity(opacity: p.dim ? hero.opacityDisabled : 1, child: withIndicator);
      },
    );
  }
}

class _Indicator extends StatelessWidget {
  final Object value;
  const _Indicator(this.value);

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    if (value == true) {
      return Container(
        width: HeroSpacing.s2,
        height: HeroSpacing.s2,
        decoration: BoxDecoration(color: hero.redpen600, shape: BoxShape.circle),
      );
    }
    return Container(
      constraints: const BoxConstraints(minWidth: HeroSpacing.s5, minHeight: HeroSpacing.s5),
      padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s1),
      decoration: BoxDecoration(color: hero.redpen600, borderRadius: BorderRadius.circular(HeroRadius.rFull)),
      alignment: Alignment.center,
      child: Text('$value', style: HeroType.textXs.copyWith(color: hero.isDark ? HeroColors.redpen950 : hero.textInverse, fontWeight: FontWeight.w600)),
    );
  }
}
