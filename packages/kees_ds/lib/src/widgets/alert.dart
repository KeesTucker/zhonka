import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'button.dart';
import 'press.dart';

enum HAlertTone { info, success, warning, danger }

/// An alert's primary or secondary action (alert.md, "Actions"). A null [onPressed] disables it.
class HAlertAction {
  final String label;
  final VoidCallback? onPressed;
  const HAlertAction({required this.label, this.onPressed});
}

/// A status message that stays on the page until the situation changes (alert.md).
class HAlert extends StatefulWidget {
  final HAlertTone tone;

  /// One line: what happened or what is true.
  final String title;

  /// What it means or what to do (`textSm`, `text`).
  final String? body;

  /// Rich body content (a list of problems), drawn after [body] in the body style.
  final Widget? child;

  /// Small and filled in the alert's colour. One per alert.
  final HAlertAction? primaryAction;

  /// Small outline in the alert's colour.
  final HAlertAction? secondaryAction;

  /// Anything custom, after the primary and secondary actions.
  final List<Widget> actions;

  /// Shows a close button; the alert fades out and removes itself. Leave off when it must stay until the problem is fixed.
  final bool dismissible;

  /// Called when closed (also shows the close button on its own, as on web).
  final VoidCallback? onDismiss;

  /// A caret folds the alert to its title line and opens it again.
  final bool collapsible;

  /// Start folded (uncontrolled).
  final bool initiallyCollapsed;

  /// Folded (controlled), with [onCollapsedChange].
  final bool? collapsed;
  final ValueChanged<bool>? onCollapsedChange;

  /// Announce it when it appears (after a save or a failed submit). Static page alerts leave this off.
  final bool announce;

  const HAlert({
    super.key,
    this.tone = HAlertTone.info,
    required this.title,
    this.body,
    this.child,
    this.primaryAction,
    this.secondaryAction,
    this.actions = const [],
    this.dismissible = false,
    this.onDismiss,
    this.collapsible = false,
    this.initiallyCollapsed = false,
    this.collapsed,
    this.onCollapsedChange,
    this.announce = false,
  });

  @override
  State<HAlert> createState() => _HAlertState();
}

class _HAlertState extends State<HAlert> {
  late bool _ownCollapsed = widget.initiallyCollapsed;
  bool _closing = false;
  bool _gone = false;

  bool get _folded => widget.collapsible && (widget.collapsed ?? _ownCollapsed);
  bool get _hasActions => widget.primaryAction != null || widget.secondaryAction != null || widget.actions.isNotEmpty;
  bool get _hasMore => widget.body != null || widget.child != null || _hasActions;
  bool get _canDismiss => widget.dismissible || widget.onDismiss != null;

  @override
  void initState() {
    super.initState();
    if (widget.announce) {
      // Live region (alert.md): assertive for warning and danger, polite otherwise, once on appearing.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final w = widget;
        SemanticsService.announce(
          [w.title, ?w.body].join('. '),
          Directionality.maybeOf(context) ?? TextDirection.ltr,
          assertiveness: w.tone == HAlertTone.warning || w.tone == HAlertTone.danger ? Assertiveness.assertive : Assertiveness.polite,
        );
      });
    }
  }

  void _toggle() {
    final next = !_folded;
    if (widget.collapsed == null) setState(() => _ownCollapsed = next);
    widget.onCollapsedChange?.call(next);
  }

  void _dismiss() {
    if (_closing) return;
    setState(() => _closing = true);
    widget.onDismiss?.call();
  }

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    if (_gone) return const SizedBox.shrink();
    final w = widget;
    final p = _TonePalette.of(hero, w.tone);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final controls = <Widget>[
      if (w.collapsible && _hasMore)
        Semantics(
          expanded: !_folded,
          child: HIconButton(
            label: _folded ? 'Show more' : 'Show less',
            icon: _folded ? PhosphorIconsRegular.caretDown : PhosphorIconsRegular.caretUp,
            size: HButtonSize.sm,
            shape: HIconButtonShape.circle,
            onPressed: _toggle,
          ),
        ),
      if (_canDismiss)
        HIconButton(label: 'Dismiss', icon: PhosphorIconsRegular.x, size: HButtonSize.sm, shape: HIconButtonShape.circle, onPressed: _dismiss),
    ];

    final more = Padding(
      padding: const EdgeInsets.only(top: HeroSpacing.s1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (w.body != null) Text(w.body!, style: HeroType.textSm.copyWith(color: hero.text)),
          if (w.child != null)
            Padding(
              padding: EdgeInsets.only(top: w.body == null ? 0 : HeroSpacing.s1),
              child: DefaultTextStyle.merge(style: HeroType.textSm.copyWith(color: hero.text), child: w.child!),
            ),
          if (_hasActions)
            Padding(
              padding: EdgeInsets.only(top: w.body == null && w.child == null ? HeroSpacing.s1 : HeroSpacing.s3),
              child: Wrap(spacing: HeroSpacing.s2, runSpacing: HeroSpacing.s2, children: [
                if (w.primaryAction != null) _AlertActionButton(action: w.primaryAction!, palette: p, primary: true),
                if (w.secondaryAction != null) _AlertActionButton(action: w.secondaryAction!, palette: p, primary: false),
                ...w.actions,
              ]),
            ),
        ],
      ),
    );

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(w.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: HeroType.textSmStrong.copyWith(color: p.text)),
        if (_hasMore)
          // AnimatedCrossFade animates size and fade, and drops the folded body from semantics and focus.
          AnimatedCrossFade(
            duration: reduce ? Duration.zero : HeroMotion.soar,
            sizeCurve: HeroMotion.easeStandard,
            firstCurve: HeroMotion.easeOut,
            secondCurve: HeroMotion.easeOut,
            crossFadeState: _folded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: more,
            secondChild: const SizedBox(width: double.infinity),
          ),
      ],
    );

    // The controls sit in a Stack so their 44 targets centre on the title line without making a one-line alert taller.
    final titleLine = HeroType.textSmStrong.fontSize! * HeroType.textSmStrong.height!;
    final controlsTop = HeroSpacing.s4 + titleLine / 2 - HeroSpacing.targetMin / 2;
    final reserve = controls.isEmpty ? HeroSpacing.s4 : HeroSpacing.s1 + controls.length * HeroSpacing.targetMin + HeroSpacing.s1;

    final box = Container(
      decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(HeroRadius.rXl), border: Border.all(color: p.border)),
      child: Stack(children: [
        Padding(
          padding: EdgeInsets.fromLTRB(HeroSpacing.s4, HeroSpacing.s4, reserve, HeroSpacing.s4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: EdgeInsets.only(top: (titleLine - HeroIconSize.md) / 2),
              child: ExcludeSemantics(child: Icon(p.icon, size: HeroIconSize.md, color: p.iconColor)),
            ),
            const SizedBox(width: HeroSpacing.s3),
            Expanded(child: text),
          ]),
        ),
        if (controls.isNotEmpty) Positioned(top: controlsTop, right: HeroSpacing.s1, child: Row(mainAxisSize: MainAxisSize.min, children: controls)),
      ]),
    );

    return AnimatedOpacity(
      opacity: _closing ? 0 : 1,
      duration: reduce ? Duration.zero : HeroMotion.dash,
      curve: HeroMotion.easeIn,
      onEnd: () {
        if (_closing && mounted) setState(() => _gone = true);
      },
      child: box,
    );
  }
}

class _TonePalette {
  final Color bg;
  final Color border;
  final Color text;
  final Color iconColor;
  final IconData icon;

  /// The primary action fill at rest, hover and press (alert.md, "Actions").
  final Color fill;
  final Color fillHover;
  final Color fillPress;

  /// Its label: white, or in dark the family's 950 (the fills mirror lighter; alert.md, Actions).
  final Color label;

  const _TonePalette(this.bg, this.border, this.text, this.iconColor, this.icon, this.fill, this.fillHover, this.fillPress, this.label);

  static _TonePalette of(HeroPalette hero, HAlertTone t) => switch (t) {
    HAlertTone.info => _TonePalette(hero.infoBg, hero.infoBorder, hero.infoText, hero.infoIcon, PhosphorIconsFill.info, hero.moss600, hero.moss700, hero.moss800, hero.isDark ? HeroColors.moss950 : hero.textInverse),
    // tick600 fails 4.5:1 with white, so success starts at 700.
    HAlertTone.success => _TonePalette(hero.successBg, hero.successBorder, hero.successText, hero.successIcon, PhosphorIconsFill.checkCircle, hero.tick700, hero.tick800, hero.tick800, hero.isDark ? HeroColors.tick950 : hero.textInverse),
    HAlertTone.warning => _TonePalette(hero.warningBg, hero.warningBorder, hero.warningText, hero.warningIcon, PhosphorIconsFill.warning, hero.cone700, hero.cone800, hero.cone800, hero.isDark ? HeroColors.cone950 : hero.textInverse),
    HAlertTone.danger => _TonePalette(hero.dangerBg, hero.dangerBorder, hero.dangerText, hero.dangerIcon, PhosphorIconsFill.warningCircle, hero.redpen600, hero.redpen700, hero.redpen800, hero.isDark ? HeroColors.redpen950 : hero.textInverse),
  };
}

/// A small action in the alert's colour: filled (primary) or outline (secondary). The button press, a 44 target.
class _AlertActionButton extends StatelessWidget {
  final HAlertAction action;
  final _TonePalette palette;
  final bool primary;
  const _AlertActionButton({required this.action, required this.palette, required this.primary});

  @override
  Widget build(BuildContext context) {
    final enabled = action.onPressed != null;
    return HPressable(
      onTap: action.onPressed,
      semanticLabel: action.label,
      builder: (context, s) {
        final hero = HeroTheme.of(context);
        final Color? fill = primary
            ? (s.pressed ? palette.fillPress : (s.hovered ? palette.fillHover : palette.fill))
            : ((s.pressed || s.hovered) && enabled ? hero.bg : null);
        final face = AnimatedContainer(
          duration: HeroMotion.dash,
          curve: HeroMotion.easeStandard,
          constraints: const BoxConstraints(minHeight: HeroSpacing.targetMin, minWidth: HeroSpacing.targetMin),
          padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s4, vertical: HeroSpacing.s2),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(HeroRadius.rButton),
            border: primary ? null : Border.all(color: palette.border),
            boxShadow: s.focused ? heroFocusRing(hero.bg, hero.focusRing) : null,
          ),
          // A Row centres the label in the 44 target, as HButton does.
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: ExcludeSemantics(
                child: Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HeroType.textSmStrong.copyWith(color: primary ? palette.label : palette.text),
                ),
              ),
            ),
          ]),
        );
        return Opacity(opacity: enabled ? 1 : hero.opacityDisabled, child: face);
      },
    );
  }
}
