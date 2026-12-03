import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';

/// Something you can pick up and put in an [HDropZone] (drag.md).
///
/// With a mouse the drag starts as soon as the pointer moves; on touch it waits for a 250 hold, so a list of
/// these still scrolls. Below `md` on touch it is off unless [touchBelowMd]: a phone cannot show the list and the
/// target together, so phones use the tap path. The source stays in place at half opacity; a copy of [feedback]
/// (or the child, at most 280 wide) is held under the pointer, tilted.
class HDraggable<T extends Object> extends StatefulWidget {
  final T data;
  final Widget child;
  final Widget? feedback;
  final bool enabled;
  final bool touchBelowMd;
  final String? semanticLabel;
  final VoidCallback? onDragStarted;
  final VoidCallback? onDragEnd;

  const HDraggable({
    super.key,
    required this.data,
    required this.child,
    this.feedback,
    this.enabled = true,
    this.touchBelowMd = false,
    this.semanticLabel,
    this.onDragStarted,
    this.onDragEnd,
  });

  /// What is in the hand right now, or null. Every [HDropZone] listens to it to show "Can take it".
  static ValueListenable<Object?> get active => _active;
  static final _active = ValueNotifier<Object?>(null);

  /// Touch waits this long before the card lifts.
  static const touchDelay = Duration(milliseconds: 250);

  /// The widest the held copy gets.
  static const feedbackMaxWidth = 280.0;

  @override
  State<HDraggable<T>> createState() => _HDraggableState<T>();
}

class _HDraggableState<T extends Object> extends State<HDraggable<T>> {
  final _tracker = RendererBinding.instance.mouseTracker;
  late bool _mouse = _tracker.mouseIsConnected;

  @override
  void initState() {
    super.initState();
    _tracker.addListener(_onMouseChanged);
  }

  @override
  void dispose() {
    _tracker.removeListener(_onMouseChanged);
    if (HDraggable._active.value == widget.data) HDraggable._active.value = null;
    super.dispose();
  }

  void _onMouseChanged() {
    if (_tracker.mouseIsConnected != _mouse && mounted) setState(() => _mouse = _tracker.mouseIsConnected);
  }

  void _started() {
    HDraggable._active.value = widget.data;
    if (!_mouse) HapticFeedback.selectionClick();
    widget.onDragStarted?.call();
  }

  void _ended() {
    if (HDraggable._active.value == widget.data) HDraggable._active.value = null;
    widget.onDragEnd?.call();
  }

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final narrow = MediaQuery.sizeOf(context).width < HeroBreakpoint.bMd;
    final on = widget.enabled && (_mouse || !narrow || widget.touchBelowMd);
    if (!on) return widget.child;

    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final feedback = _Feedback(tilt: !reduce, child: widget.feedback ?? widget.child);
    final ghost = Opacity(opacity: hero.opacityDisabled, child: widget.child);
    final child = Semantics(label: widget.semanticLabel, hint: 'Draggable', child: widget.child);

    if (_mouse) {
      return Draggable<T>(
        data: widget.data,
        feedback: feedback,
        childWhenDragging: ghost,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        onDragStarted: _started,
        onDragEnd: (_) => _ended(),
        child: MouseRegion(cursor: SystemMouseCursors.grab, child: child),
      );
    }
    return LongPressDraggable<T>(
      data: widget.data,
      delay: HDraggable.touchDelay,
      feedback: feedback,
      childWhenDragging: ghost,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: _started,
      onDragEnd: (_) => _ended(),
      child: child,
    );
  }
}

/// The copy in the hand: raised, ringed, tilted, a little to the right of the pointer so it never hides the target.
class _Feedback extends StatelessWidget {
  final bool tilt;
  final Widget child;
  const _Feedback({required this.tilt, required this.child});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final card = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: HDraggable.feedbackMaxWidth),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: hero.surfaceRaised,
          borderRadius: BorderRadius.circular(HeroRadius.r2xl),
          border: Border.all(color: hero.moss300),
          boxShadow: hero.shadowFly,
        ),
        // The copy is drawn in the overlay, above any DefaultTextStyle: give it one, or text shows the debug style.
        child: DefaultTextStyle(
          style: HeroType.textSm.copyWith(color: hero.text, decoration: TextDecoration.none),
          child: ClipRRect(borderRadius: BorderRadius.circular(HeroRadius.r2xl), child: child),
        ),
      ),
    );
    return Transform.translate(
      offset: const Offset(HeroSpacing.s3, -HeroSpacing.s3),
      child: tilt ? Transform.rotate(angle: -0.035, child: card) : card,
    );
  }
}

/// A place that takes what an [HDraggable] holds (drag.md). Idle, then a faint dashed outline while something it
/// accepts is in the hand anywhere, then a wash, a stronger outline and [label] while it is over this zone. The
/// child never moves: everything is drawn around it.
class HDropZone<T extends Object> extends StatelessWidget {
  final Widget child;
  final ValueChanged<T> onDrop;
  final bool Function(T)? accepts;
  final String? label;
  final double radius;

  const HDropZone({
    super.key,
    required this.child,
    required this.onDrop,
    this.accepts,
    this.label,
    this.radius = HeroRadius.r2xl,
  });

  bool _takes(Object? data) => data is T && (accepts?.call(data) ?? true);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Object?>(
      valueListenable: HDraggable.active,
      builder: (context, held, _) => DragTarget<T>(
        onWillAcceptWithDetails: (d) => _takes(d.data),
        onAcceptWithDetails: (d) => onDrop(d.data),
        builder: (context, candidates, _) {
          final hero = HeroTheme.of(context);
          final hovered = candidates.isNotEmpty;
          final armed = hovered || _takes(held);
          return Semantics(
            label: hovered ? label : null,
            child: CustomPaint(
              foregroundPainter: armed ? _DashedOutline(radius: radius, hovered: hovered, hero: hero) : null,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: HeroMotion.dash,
                    decoration: BoxDecoration(
                      color: hovered ? hero.surfaceSelected : null,
                      borderRadius: BorderRadius.circular(radius),
                    ),
                    child: child,
                  ),
                  if (hovered && label != null)
                    Positioned(
                      top: -HeroSpacing.s3,
                      left: 0,
                      right: 0,
                      child: Center(child: _Label(label!)),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s3 - 2, vertical: 2),
      decoration: BoxDecoration(
        color: hero.bg,
        borderRadius: BorderRadius.circular(HeroRadius.rFull),
        border: Border.all(color: hero.moss300),
      ),
      child: Text(text, style: HeroType.titleXs.copyWith(color: hero.moss700)),
    );
  }
}

/// The dashed outline, 4 outside the child: faint while armed, stronger while hovered.
class _DashedOutline extends CustomPainter {
  final double radius;
  final bool hovered;
  final HeroPalette hero;
  const _DashedOutline({required this.radius, required this.hovered, required this.hero});

  static const _gap = HeroSpacing.s1;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      (Offset.zero & size).inflate(_gap),
      Radius.circular(radius + _gap),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = hovered ? 2 : 1.5
      ..color = hovered ? hero.moss500 : hero.moss300;
    final path = Path()..addRRect(rect);
    const dash = 6.0, space = 4.0;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, (d + dash).clamp(0, metric.length)), paint);
        d += dash + space;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline old) => old.hovered != hovered || old.radius != radius || old.hero != hero;
}
