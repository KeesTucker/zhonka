import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';

/// The press behaviour every tappable hero-ds surface shares (Button spec, "States").
///
/// Pressed is a darker fill (the caller paints it from [pressed]) plus a shrink
/// sized so the longest edge moves [HeroMotion.pressTravel]. A quick tap still
/// shows: the pressed state holds at least [HeroMotion.pressHold].
/// Seeded from the SEN app's `HPressState`, with the fixed 0.97 scale replaced
/// by [HeroMotion.pressScale].
class HPressable extends StatefulWidget {
  final Widget Function(BuildContext context, HPressState state) builder;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool button;
  final bool selected;

  /// Turn off the shrink where the surface sits in a group that should not move (a row in a ListGroup still shrinks; a tab does not).
  final bool shrink;

  final bool haptics;

  const HPressable({
    super.key,
    required this.builder,
    this.onTap,
    this.semanticLabel,
    this.button = true,
    this.selected = false,
    this.shrink = true,
    this.haptics = true,
  });

  @override
  State<HPressable> createState() => _HPressableState();
}

/// What a [HPressable] builder paints from.
class HPressState {
  final bool pressed;
  final bool hovered;
  final bool focused;
  final bool enabled;
  const HPressState({required this.pressed, required this.hovered, required this.focused, required this.enabled});
}

class _HPressableState extends State<HPressable> {
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;
  DateTime _pressedAt = DateTime.now();
  int _sequence = 0;
  Size _size = Size.zero;

  bool get _enabled => widget.onTap != null;

  void _down() {
    _sequence++;
    _pressedAt = DateTime.now();
    if (widget.haptics) HapticFeedback.selectionClick();
    if (!_pressed) setState(() => _pressed = true);
  }

  Future<void> _up() async {
    final sequence = _sequence;
    final held = DateTime.now().difference(_pressedAt);
    if (held < HeroMotion.pressHold) await Future<void>.delayed(HeroMotion.pressHold - held);
    if (!mounted || sequence != _sequence) return;
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = HPressState(pressed: _pressed, hovered: _hovered, focused: _focused, enabled: _enabled);
    final longest = _size.longestSide;
    final scale = (_pressed && widget.shrink) ? HeroMotion.pressScale(longest) : 1.0;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Semantics(
      button: widget.button,
      enabled: _enabled,
      // null, not false: false still gives the node a selected state, so every button read as "not selected".
      selected: widget.selected ? true : null,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            widget.onTap?.call();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: _enabled ? (_) => _down() : null,
          onTapUp: _enabled ? (_) => _up() : null,
          onTapCancel: _enabled ? _up : null,
          child: _SizeReporter(
            onSize: (s) => _size = s,
            child: AnimatedScale(
              scale: reduceMotion ? 1.0 : scale,
              duration: _pressed ? HeroMotion.pressIn : HeroMotion.pressOut,
              curve: _pressed ? HeroMotion.pressEaseIn : HeroMotion.pressEaseOut,
              child: widget.builder(context, state),
            ),
          ),
        ),
      ),
    );
  }
}

/// Records the child's laid-out size so the press scale can be tied to it.
class _SizeReporter extends SingleChildRenderObjectWidget {
  final ValueChanged<Size> onSize;
  const _SizeReporter({required this.onSize, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSizeReporter(onSize);

  @override
  void updateRenderObject(BuildContext context, _RenderSizeReporter renderObject) => renderObject.onSize = onSize;
}

class _RenderSizeReporter extends RenderProxyBox {
  ValueChanged<Size> onSize;
  _RenderSizeReporter(this.onSize);

  @override
  void performLayout() {
    super.performLayout();
    onSize(size);
  }
}

/// The keyboard focus ring: 2px gap plus 2px [ring] (`focusRing`), drawn as two outer shadows (Button spec, "Focus").
/// Shadows paint in list order, so the 4px ring goes first and the 2px gap is painted over it. Widgets pass
/// both from [HeroTheme.of] so the ring follows dark mode.
List<BoxShadow> heroFocusRing(Color gap, [Color ring = HeroColors.focusRing]) => [
  BoxShadow(color: ring, spreadRadius: 4),
  BoxShadow(color: gap, spreadRadius: 2),
];
