import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'sheet.dart';

/// The two forms a SidePeek presents in (side-peek.md, bottom-sheet.md "Adaptive presentation").
enum HSidePeekForm { peek, sheet }

/// Tells an [HSidePeek] which form its route chose. The route provides it; wrap a frame in one to draw a form outside a route.
class HSidePeekScope extends InheritedWidget {
  final HSidePeekForm form;
  const HSidePeekScope({super.key, required this.form, required super.child});

  static HSidePeekForm? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<HSidePeekScope>()?.form;

  @override
  bool updateShouldNotify(HSidePeekScope oldWidget) => oldWidget.form != form;
}

/// The SidePeek frame (side-peek.md, "API (Flutter)"): header, a body that scrolls between it and a pinned footer.
/// The same frame is the side peek from 1024 wide and the full-height sheet below it; open it with
/// [HSidePeekPage] or [showHSidePeek]. Outside a route, give it a bounded height.
class HSidePeek extends StatelessWidget {
  final String? title;

  /// A line under the title (`textSm`, `textMuted`). Part of the standard title row, so [header] replaces it.
  final String? description;

  /// Replaces the standard title row for a custom header. Keep a close button in it.
  final Widget? header;

  /// One action on the opposite side to the close.
  final Widget? headerAction;

  /// Pinned actions: right-aligned in a peek (Cancel ghost, primary last); stacked full width in the sheet, primary on top.
  final List<Widget>? footer;
  final bool showClose;

  /// What the close does. Defaults to popping the route.
  final VoidCallback? onClose;

  /// The body. It scrolls; padding 16 at the sides. Put white cards on the canvas surface.
  final Widget child;

  const HSidePeek({
    super.key,
    this.title,
    this.description,
    this.header,
    this.headerAction,
    this.footer,
    this.showClose = true,
    this.onClose,
    required this.child,
  });

  /// The form this frame is in: the route's choice, or by width (1024, `HeroLayout.wide`) outside a route.
  static HSidePeekForm formOf(BuildContext context) =>
      HSidePeekScope.maybeOf(context) ?? (MediaQuery.sizeOf(context).width >= HeroLayout.wide ? HSidePeekForm.peek : HSidePeekForm.sheet);

  static bool isPeek(BuildContext context) => formOf(context) == HSidePeekForm.peek;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final peek = isPeek(context);
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final close = showClose ? (onClose ?? () => Navigator.maybePop(context)) : null;
    final actions = footer ?? const <Widget>[];

    final head = header == null
        ? HSheetHeader(title: title, onClose: close, action: headerAction, closeOnRight: peek, showHandle: !peek)
        : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (!peek) const HSheetHandle(), header!]);

    final Widget? foot = actions.isEmpty
        ? null
        : Container(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: hero.border))),
            padding: EdgeInsets.fromLTRB(HeroSpacing.s6, HeroSpacing.s4, HeroSpacing.s6, HeroSpacing.s4 + bottomSafe),
            child: peek
                ? Wrap(alignment: WrapAlignment.end, spacing: HeroSpacing.s2, runSpacing: HeroSpacing.s2, children: actions)
                // The phone sheet (bottom-sheet.md): full width, primary (given last) on top, as the Dialog sheet.
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                    for (final (i, a) in actions.reversed.indexed) ...[if (i > 0) const SizedBox(height: HeroSpacing.s2), a],
                  ]),
          );

    final radius = peek ? BorderRadius.circular(HeroRadius.r3xl) : const BorderRadius.vertical(top: Radius.circular(HeroRadius.r3xl));
    return Container(
      decoration: BoxDecoration(color: hero.canvasSheet, borderRadius: radius, boxShadow: hero.shadowFly),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        head,
        if (header == null && description != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(HeroSpacing.s6, 0, HeroSpacing.s6, HeroSpacing.s2),
            child: Text(description!, textAlign: TextAlign.center, style: HeroType.textSm.copyWith(color: hero.textMuted)),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(HeroSpacing.s4, HeroSpacing.s2, HeroSpacing.s4, HeroSpacing.s4 + (foot == null ? bottomSafe : 0)),
            child: child,
          ),
        ),
        ?foot,
      ]),
    );
  }
}

/// A go_router / Navigator 2 page that presents an [HSidePeek] (side-peek.md, "API (Flutter)"):
/// a side peek from 1024 wide, the full-height sheet below it. [allowSidePeek] false keeps the sheet at every width.
class HSidePeekPage<T> extends Page<T> {
  final WidgetBuilder builder;
  final bool allowSidePeek;

  const HSidePeekPage({required this.builder, this.allowSidePeek = true, super.key, super.name, super.arguments, super.restorationId});

  @override
  Route<T> createRoute(BuildContext context) =>
      _SidePeekRoute<T>(builder: builder, allowSidePeek: allowSidePeek, palette: HeroTheme.of(context), settings: this);
}

/// Pushes the SidePeek route on the root navigator (side-peek.md). Resolves with the value it is popped with.
Future<T?> showHSidePeek<T>(BuildContext context, {required WidgetBuilder builder, bool allowSidePeek = true}) =>
    Navigator.of(context, rootNavigator: true).push<T>(_SidePeekRoute<T>(builder: builder, allowSidePeek: allowSidePeek, palette: HeroTheme.of(context)));

/// The one route behind both forms. It picks the form by width at build time, so rotating or resizing re-presents it.
class _SidePeekRoute<T> extends PageRoute<T> {
  final WidgetBuilder _builder;
  final bool _allowSidePeek;

  /// The opener's mode, for the barrier (a route has no context of its own).
  final HeroPalette _palette;
  _SidePeekRoute({required WidgetBuilder builder, required bool allowSidePeek, required HeroPalette palette, super.settings})
    : _builder = builder,
      _allowSidePeek = allowSidePeek,
      _palette = palette;

  // A page-based route reads its page, so go_router rebuilds reach the content.
  HSidePeekPage<T>? get _page => settings is HSidePeekPage<T> ? settings as HSidePeekPage<T> : null;
  WidgetBuilder get builder => _page?.builder ?? _builder;
  bool get allowSidePeek => _page?.allowSidePeek ?? _allowSidePeek;

  @override
  bool get opaque => false;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => 'Close';
  @override
  Color? get barrierColor => _palette.overlay.withValues(alpha: _palette.opacityScrim);
  @override
  Curve get barrierCurve => HeroMotion.easeOut;
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => HeroMotion.soar;
  @override
  Duration get reverseTransitionDuration => HeroMotion.leap;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      _SidePeekLayout(route: this, animation: animation);

  // The layout animates the surface itself, by form.
  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) => child;
}

/// Drag past this share of the sheet's height, or fling faster than [_flingVelocity], to close it.
const double _dragCloseFraction = 0.25;

/// px/s. Not a token: a gesture threshold (Flutter's own sheet uses 700).
const double _flingVelocity = 700;

class _SidePeekLayout extends StatefulWidget {
  final _SidePeekRoute<dynamic> route;
  final Animation<double> animation;
  const _SidePeekLayout({required this.route, required this.animation});

  @override
  State<_SidePeekLayout> createState() => _SidePeekLayoutState();
}

class _SidePeekLayoutState extends State<_SidePeekLayout> {
  late final CurvedAnimation _curve = CurvedAnimation(parent: widget.animation, curve: HeroMotion.easeOut, reverseCurve: HeroMotion.easeIn);
  double _drag = 0;
  bool _dragging = false;

  @override
  void dispose() {
    _curve.dispose();
    super.dispose();
  }

  void _dragEnd(double velocity, double height) {
    final close = velocity > _flingVelocity || _drag > height * _dragCloseFraction;
    setState(() {
      _dragging = false;
      if (!close) _drag = 0;
    });
    if (close) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final mq = MediaQuery.of(context);
    final route = widget.route;
    final peek = route.allowSidePeek && mq.size.width >= HeroLayout.wide;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    // Routes sit outside any Material, so give text a style (as dialog.dart).
    final frame = DefaultTextStyle(
      style: HeroType.textSm.copyWith(color: hero.text),
      child: HSidePeekScope(form: peek ? HSidePeekForm.peek : HSidePeekForm.sheet, child: Builder(builder: route.builder)),
    );

    if (peek) {
      final width = math.min(HeroLayout.sidePeek, HeroLayout.sidePeekMaxFraction * mq.size.width);
      final travel = width + HeroSpacing.s4 + mq.padding.right;
      // 8 inside the safe area, shrinking above the keyboard so the footer stays reachable.
      final surface = MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: MediaQuery.removePadding(context: context, removeTop: true, removeBottom: true, removeLeft: true, removeRight: true, child: frame),
      );
      return Stack(children: [
        Positioned(
          top: mq.padding.top + HeroSpacing.s2,
          right: mq.padding.right + HeroSpacing.s2,
          bottom: math.max(mq.padding.bottom, mq.viewInsets.bottom) + HeroSpacing.s2,
          width: width,
          child: reduce
              ? FadeTransition(opacity: _curve, child: surface)
              // Enters from just past the right edge.
              : AnimatedBuilder(
                  animation: _curve,
                  builder: (context, child) => Transform.translate(offset: Offset((1 - _curve.value) * travel, 0), child: child),
                  child: surface,
                ),
        ),
      ]);
    }

    // The full-height sheet: 64 from the top, riding above the keyboard.
    final height = mq.size.height - HeroSpacing.s16 - mq.viewInsets.bottom;
    final surface = MediaQuery.removeViewInsets(
      context: context,
      removeBottom: true,
      child: MediaQuery.removePadding(context: context, removeTop: true, child: frame),
    );
    final dragged = GestureDetector(
      // The body's scroll view wins drags inside it, so this drags by the handle and header (bottom-sheet.md).
      onVerticalDragStart: (_) => setState(() => _dragging = true),
      onVerticalDragUpdate: (d) => setState(() => _drag = math.max(0, _drag + d.primaryDelta!)),
      onVerticalDragEnd: (d) => _dragEnd(d.primaryVelocity ?? 0, height),
      onVerticalDragCancel: () => _dragEnd(0, height),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _drag),
        duration: _dragging || reduce ? Duration.zero : HeroMotion.leap,
        curve: HeroMotion.easeOut,
        builder: (context, dy, child) => Transform.translate(offset: Offset(0, dy), child: child),
        child: surface,
      ),
    );
    return Stack(children: [
      Positioned(
        top: HeroSpacing.s16,
        left: 0,
        right: 0,
        bottom: mq.viewInsets.bottom,
        child: reduce
            ? FadeTransition(opacity: _curve, child: dragged)
            : SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(_curve), child: dragged),
      ),
    ]);
  }
}
