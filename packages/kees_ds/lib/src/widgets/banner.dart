import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'press.dart';
import 'progress.dart';

enum HBannerState { working, done, failed, info }

enum HBannerPlacement { floating, inline }

/// Reports background work or invites the next step, and opens the place to act (banner.md).
/// Only [HBannerState.failed] is coloured.
class HBanner extends StatefulWidget {
  final HBannerState state;
  final IconData? icon;

  /// The glyph colour for a state the caller marks, such as "needs you" in crayon purple (banner.md).
  final Color? iconColor;
  final Color? iconTileColor;
  final String title;
  final String? eyebrow;
  final String? body;
  final Widget? trailing;
  final double? progress;
  final Widget? action;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;
  final HBannerPlacement placement;

  /// The one-line sidebar form: glyph and title only (banner.md, "In the desktop sidebar").
  final bool compact;

  /// A floating banner hides on scroll down and returns on scroll up.
  final ScrollController? scrollController;

  const HBanner({
    super.key,
    this.state = HBannerState.info,
    this.icon,
    this.iconColor,
    this.iconTileColor,
    required this.title,
    this.eyebrow,
    this.body,
    this.trailing,
    this.progress,
    this.action,
    this.onTap,
    this.onDismiss,
    this.placement = HBannerPlacement.floating,
    this.compact = false,
    this.scrollController,
  });

  @override
  State<HBanner> createState() => _HBannerState();
}

class _HBannerState extends State<HBanner> {
  bool _hidden = false;
  double _last = 0;

  @override
  void initState() {
    super.initState();
    widget.scrollController?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(HBanner old) {
    super.didUpdateWidget(old);
    if (old.scrollController != widget.scrollController) {
      old.scrollController?.removeListener(_onScroll);
      widget.scrollController?.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    final sc = widget.scrollController;
    if (sc == null || !sc.hasClients) return;
    final delta = sc.offset - _last;
    _last = sc.offset;
    if (delta > 2 && !_hidden) setState(() => _hidden = true);
    if (delta < -2 && _hidden) setState(() => _hidden = false);
  }

  bool get _failed => widget.state == HBannerState.failed;

  Widget _glyph() {
    final hero = HeroTheme.of(context);
    final color = widget.iconColor ?? (_failed ? hero.dangerIcon : hero.text);
    return switch (widget.state) {
      HBannerState.working => HSpinner(size: HeroIconSize.md, color: widget.iconColor ?? hero.moss600),
      HBannerState.done => Icon(widget.icon ?? PhosphorIconsRegular.sparkle, size: HeroIconSize.md, color: color),
      HBannerState.failed => Icon(PhosphorIconsRegular.arrowClockwise, size: HeroIconSize.md, color: color),
      HBannerState.info => Icon(widget.icon ?? PhosphorIconsRegular.info, size: HeroIconSize.md, color: color),
    };
  }

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final w = widget;
    final floating = w.placement == HBannerPlacement.floating;
    final tile = Container(
      width: HeroSpacing.s8,
      height: HeroSpacing.s8,
      decoration: BoxDecoration(color: w.iconTileColor ?? hero.bg, borderRadius: BorderRadius.circular(HeroRadius.rLg)),
      alignment: Alignment.center,
      child: _glyph(),
    );

    Widget content;
    if (w.compact) {
      content = Row(children: [
        SizedBox(width: HeroIconSize.md, child: _glyph()),
        const SizedBox(width: HeroSpacing.s2),
        Expanded(child: Text(w.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: HeroType.textSmStrong.copyWith(color: _failed ? hero.dangerText : hero.text))),
      ]);
    } else {
      content = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          tile,
          const SizedBox(width: HeroSpacing.s3),
          Expanded(
            child: AnimatedSwitcher(
              duration: HeroMotion.dash,
              layoutBuilder: (current, previous) => Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
              child: Column(
                key: ValueKey('${w.state}${w.title}${w.eyebrow}${w.body}'),
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (w.eyebrow != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(w.eyebrow!, maxLines: 1, overflow: TextOverflow.ellipsis, style: HeroType.textXs.copyWith(color: _failed ? hero.dangerText : hero.textMuted)),
                    ),
                  Text(w.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: HeroType.textSmStrong.copyWith(color: _failed && w.eyebrow == null ? hero.dangerText : hero.text, fontWeight: FontWeight.w600)),
                  if (w.body != null && w.body!.isNotEmpty)
                    Text(w.body!, maxLines: 2, overflow: TextOverflow.ellipsis, style: HeroType.textXs.copyWith(color: hero.textMuted)),
                ],
              ),
            ),
          ),
          if (w.trailing != null) ...[const SizedBox(width: HeroSpacing.s3), w.trailing!]
          else if (w.onTap != null && w.action == null) ...[
            const SizedBox(width: HeroSpacing.s2),
            Icon(PhosphorIconsRegular.caretRight, size: HeroIconSize.sm, color: hero.textMuted),
          ],
          if (w.onDismiss != null && w.state != HBannerState.working && w.state != HBannerState.failed)
            GestureDetector(
              onTap: w.onDismiss,
              behavior: HitTestBehavior.opaque,
              child: SizedBox.square(dimension: HeroSpacing.targetMin, child: Icon(PhosphorIconsRegular.x, size: HeroIconSize.sm, color: hero.textMuted)),
            ),
        ]),
        if (w.progress != null) ...[const SizedBox(height: HeroSpacing.s2), HProgress(value: w.progress!, size: HProgressSize.sm)],
        if (w.action != null) ...[const SizedBox(height: HeroSpacing.s3), w.action!],
      ]);
    }

    Widget surface(bool pressed) => AnimatedContainer(
      duration: HeroMotion.dash,
      constraints: BoxConstraints(minHeight: floating && !w.compact ? HeroSpacing.s16 : 0),
      padding: EdgeInsets.symmetric(horizontal: w.compact ? HeroSpacing.s3 : HeroSpacing.s3 + 2, vertical: w.compact ? HeroSpacing.s2 + 2 : HeroSpacing.s3),
      decoration: BoxDecoration(
        color: _failed ? hero.dangerBg : (pressed ? hero.surfaceHover : hero.surface),
        borderRadius: BorderRadius.circular(w.compact ? HeroRadius.rXl : HeroRadius.r2xl),
        border: Border.all(color: _failed ? hero.dangerBorder : hero.bg),
        // card.md: only the capture banner keeps a very soft shadow.
        boxShadow: floating && !w.compact ? hero.shadowRest : null,
      ),
      child: content,
    );

    final body = w.onTap == null
        ? surface(false)
        : HPressable(
            onTap: w.onTap,
            semanticLabel: [w.eyebrow, w.title, w.body].whereType<String>().join(', '),
            builder: (context, s) => surface(s.pressed),
          );

    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSlide(
      offset: _hidden ? const Offset(0, 2) : Offset.zero,
      duration: reduce ? Duration.zero : HeroMotion.leap,
      curve: HeroMotion.easeStandard,
      child: body,
    );
  }
}
