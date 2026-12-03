import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import 'press.dart';

enum HToastTone { info, success, warning, danger }

/// The toast's one action, usually Undo. Tapping it also closes the toast.
class HToastAction {
  final String label;
  final VoidCallback onPressed;
  const HToastAction({required this.label, required this.onPressed});
}

/// A short confirmation that comes and goes (toast.md). One at a time on phones:
/// a new toast replaces the current one. Inserted into the root overlay so it sits
/// above sheets and survives a sheet closing.
abstract final class HToast {
  static OverlayEntry? _current;
  static void Function()? _closeCurrent;

  /// [bottom] is how far above the screen's bottom edge the toast sits: the app passes its
  /// shell height so the toast clears the bottom nav, the capture bar and the banner.
  static void show(
    BuildContext context, {
    required String message,
    HToastTone? tone,
    HToastAction? action,
    IconData? icon,
    Duration? duration,
    double? bottom,
  }) {
    _closeCurrent?.call();
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _Toast(
        message: message,
        tone: tone,
        action: action,
        icon: icon,
        bottom: bottom,
        duration:
            duration ??
            (action == null
                ? const Duration(seconds: 5)
                : const Duration(seconds: 8)),
        register: (close) => _closeCurrent = close,
        onGone: () {
          if (entry.mounted) entry.remove();
          if (identical(_current, entry)) {
            _current = null;
            _closeCurrent = null;
          }
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    // ignore: deprecated_member_use
    SemanticsService.announce(
      message,
      direction,
      assertiveness: tone == HToastTone.danger
          ? Assertiveness.assertive
          : Assertiveness.polite,
    );
  }
}

class _Toast extends StatefulWidget {
  final String message;
  final HToastTone? tone;
  final HToastAction? action;
  final IconData? icon;
  final double? bottom;
  final Duration duration;
  final void Function(void Function()) register;
  final VoidCallback onGone;

  const _Toast({
    required this.message,
    this.tone,
    this.action,
    this.icon,
    this.bottom,
    required this.duration,
    required this.register,
    required this.onGone,
  });

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: HeroMotion.soar,
    reverseDuration: HeroMotion.dash,
  );
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    widget.register(_close);
    _c.forward();
    _timer = Timer(widget.duration, _close);
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    _timer?.cancel();
    if (!mounted) return widget.onGone();
    _c.reverse().whenComplete(widget.onGone);
  }

  void _pause() => _timer?.cancel();
  void _resume() {
    _timer?.cancel();
    _timer = Timer(widget.duration, _close);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  (IconData, Color) get _glyph => switch (widget.tone) {
    null => (
      widget.icon ?? PhosphorIconsFill.checkCircle,
      HeroColors.bark400,
    ),
    HToastTone.info => (PhosphorIconsFill.info, HeroColors.moss200),
    HToastTone.success => (PhosphorIconsFill.checkCircle, HeroColors.tick100),
    HToastTone.warning => (PhosphorIconsFill.warning, HeroColors.cone200),
    HToastTone.danger => (
      PhosphorIconsFill.warningCircle,
      HeroColors.redpen200,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final (icon, iconColor) = _glyph;
    final curve = CurvedAnimation(parent: _c, curve: HeroMotion.easeOut);
    return Positioned(
      left: HeroSpacing.s4,
      right: HeroSpacing.s4,
      bottom: widget.bottom ?? (mq.padding.bottom + HeroSpacing.s4),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.4),
                end: Offset.zero,
              ).animate(curve),
              child: Dismissible(
                key: const ValueKey('hero-toast'),
                direction: DismissDirection.down,
                onDismissed: (_) => widget.onGone(),
                // The root overlay sits outside any Material: give the text a style so no debug underline shows.
                child: DefaultTextStyle(
                  style: HeroType.textSm.copyWith(
                    color: HeroColors.textInverse,
                  ),
                  child: Listener(
                    onPointerDown: (_) => _pause(),
                    onPointerUp: (_) => _resume(),
                    child: Semantics(
                      liveRegion: true,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: HeroContainer.cMd,
                        ),
                        child: Container(
                          padding: const EdgeInsets.only(
                            left: HeroSpacing.s4,
                            right: HeroSpacing.s2,
                            top: HeroSpacing.s2,
                            bottom: HeroSpacing.s2,
                          ),
                          decoration: BoxDecoration(
                            color: HeroColors.surfaceInverse,
                            borderRadius: BorderRadius.circular(HeroRadius.rXl),
                            boxShadow: HeroShadows.fly,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                size: HeroIconSize.md,
                                color: iconColor,
                              ),
                              const SizedBox(width: HeroSpacing.s3),
                              Flexible(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: HeroSpacing.s1,
                                  ),
                                  child: Text(
                                    widget.message,
                                    style: HeroType.textSmStrong.copyWith(
                                      color: HeroColors.textInverse,
                                    ),
                                  ),
                                ),
                              ),
                              if (widget.action != null)
                                HPressable(
                                  onTap: () {
                                    widget.action!.onPressed();
                                    _close();
                                  },
                                  semanticLabel: widget.action!.label,
                                  builder: (context, s) => Container(
                                    constraints: const BoxConstraints(
                                      minHeight: HeroSpacing.targetMin,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: HeroSpacing.s3,
                                    ),
                                    margin: const EdgeInsets.only(
                                      left: HeroSpacing.s2,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: s.pressed
                                          ? HeroColors.moss800
                                          : (s.hovered
                                                ? HeroColors.moss700
                                                : null),
                                      borderRadius: BorderRadius.circular(
                                        HeroRadius.rXl,
                                      ),
                                    ),
                                    child: Text(
                                      widget.action!.label,
                                      style: HeroType.textSmStrong.copyWith(
                                        color: HeroColors.bark300,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              HPressable(
                                onTap: _close,
                                semanticLabel: 'Dismiss',
                                builder: (context, s) => SizedBox.square(
                                  dimension: HeroSpacing.targetMin,
                                  child: Center(
                                    child: Icon(
                                      PhosphorIconsRegular.x,
                                      size: HeroIconSize.sm,
                                      color: HeroColors.textInverseMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
