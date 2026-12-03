import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'press.dart' show heroFocusRing;

const _track = HeroSpacing.s2;
const _thumb = HeroSpacing.s5;
const _ring = 2.0;

/// Set a value on a continuous range, applied while dragging (slider.md): volume, brightness, a blend.
/// The Progress md track with a `primary` fill and a `knob` thumb ringed in `primary`.
class HSlider extends StatefulWidget {
  final double value;

  /// Reports while dragging. Null disables the whole control.
  final ValueChanged<double>? onChanged;

  /// Reports once when a drag or key press ends, for anything expensive.
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;

  /// Snaps the value to multiples of this from [min]. Keys move one step; without it, a twentieth of the range.
  final double? step;
  final String? label;

  /// Keeps [label] for screen readers but leaves it off the screen.
  final bool hideLabel;

  /// The current value as shown at the end of the label row ("65%").
  final String? valueLabel;

  /// What a screen reader says for the value; defaults to [valueLabel], then a percentage.
  final String? semanticValue;

  const HSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.step,
    this.label,
    this.hideLabel = false,
    this.valueLabel,
    this.semanticValue,
  }) : assert(max > min);

  @override
  State<HSlider> createState() => _HSliderState();
}

class _HSliderState extends State<HSlider> {
  bool _hovered = false;
  bool _focused = false;
  bool _dragging = false;

  bool get _enabled => widget.onChanged != null;
  double get _range => widget.max - widget.min;
  double get _keyStep => widget.step ?? _range / 20;
  double get _t => ((widget.value - widget.min) / _range).clamp(0.0, 1.0);

  double _snap(double v) {
    final step = widget.step;
    final snapped = step == null ? v : widget.min + ((v - widget.min) / step).round() * step;
    return snapped.clamp(widget.min, widget.max);
  }

  void _set(double v, {bool end = false}) {
    final next = _snap(v);
    if (next != widget.value) widget.onChanged?.call(next);
    if (end) widget.onChangeEnd?.call(next);
  }

  void _setFromDx(double dx, double width, {bool end = false}) {
    final usable = width - _thumb;
    var t = ((dx - _thumb / 2) / usable).clamp(0.0, 1.0);
    if (Directionality.of(context) == TextDirection.rtl) t = 1 - t;
    _set(widget.min + t * _range, end: end);
  }

  void _nudge(double by) => _set(widget.value + by, end: true);

  String _percent([double? v]) => '${(((v ?? widget.value) - widget.min) / _range * 100).clamp(0, 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final active = _hovered || _dragging;
    final label = widget.label;
    final showLabelRow = (label != null && !widget.hideLabel) || widget.valueLabel != null;

    final control = LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final usable = width - _thumb;
        final x = (rtl ? 1 - _t : _t) * usable;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (d) => _setFromDx(d.localPosition.dx, width) : null,
          onTapUp: _enabled ? (d) => _setFromDx(d.localPosition.dx, width, end: true) : null,
          onHorizontalDragStart: _enabled
              ? (d) {
                  setState(() => _dragging = true);
                  _setFromDx(d.localPosition.dx, width);
                }
              : null,
          onHorizontalDragUpdate: _enabled ? (d) => _setFromDx(d.localPosition.dx, width) : null,
          onHorizontalDragEnd: _enabled
              ? (_) {
                  setState(() => _dragging = false);
                  widget.onChangeEnd?.call(widget.value);
                }
              : null,
          onHorizontalDragCancel: _enabled ? () => setState(() => _dragging = false) : null,
          child: SizedBox(
            height: HeroSpacing.targetMin,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // The track, inset by half the thumb so the thumb's centre lands on the ends.
                Positioned(
                  left: _thumb / 2,
                  right: _thumb / 2,
                  child: Container(
                    height: _track,
                    decoration: BoxDecoration(color: hero.track, borderRadius: BorderRadius.circular(HeroRadius.rFull)),
                  ),
                ),
                // The fill runs from the start to the thumb's centre, never shorter than it is tall.
                if (_t > 0)
                  PositionedDirectional(
                    start: _thumb / 2,
                    child: Container(
                      width: _t * usable < _track ? _track : _t * usable,
                      height: _track,
                      decoration: BoxDecoration(color: hero.primary, borderRadius: BorderRadius.circular(HeroRadius.rFull)),
                    ),
                  ),
                Positioned(
                  left: x,
                  child: AnimatedContainer(
                    duration: HeroMotion.dash,
                    curve: HeroMotion.easeStandard,
                    width: _thumb,
                    height: _thumb,
                    decoration: BoxDecoration(
                      color: hero.knob,
                      shape: BoxShape.circle,
                      border: Border.all(color: active ? hero.primaryHover : hero.primary, width: _ring),
                      boxShadow: [...hero.shadowRest, if (_focused) ...heroFocusRing(hero.bg, hero.focusRing)],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    final increase = rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight;
    final decrease = rtl ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft;
    final page = _range / 10;

    return Semantics(
      slider: true,
      enabled: _enabled,
      label: label,
      value: widget.semanticValue ?? widget.valueLabel ?? _percent(),
      increasedValue: _percent(_snap(widget.value + _keyStep)),
      decreasedValue: _percent(_snap(widget.value - _keyStep)),
      onIncrease: _enabled ? () => _nudge(_keyStep) : null,
      onDecrease: _enabled ? () => _nudge(-_keyStep) : null,
      excludeSemantics: true,
      child: Opacity(
        opacity: _enabled ? 1 : hero.opacityDisabled,
        child: FocusableActionDetector(
          enabled: _enabled,
          mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onShowHoverHighlight: (v) => setState(() => _hovered = v),
          onShowFocusHighlight: (v) => setState(() => _focused = v),
          shortcuts: {
            SingleActivator(increase): const _Step(1),
            const SingleActivator(LogicalKeyboardKey.arrowUp): const _Step(1),
            SingleActivator(decrease): const _Step(-1),
            const SingleActivator(LogicalKeyboardKey.arrowDown): const _Step(-1),
            const SingleActivator(LogicalKeyboardKey.pageUp): const _Step(1, page: true),
            const SingleActivator(LogicalKeyboardKey.pageDown): const _Step(-1, page: true),
            const SingleActivator(LogicalKeyboardKey.home): const _Step(-1, toEnd: true),
            const SingleActivator(LogicalKeyboardKey.end): const _Step(1, toEnd: true),
          },
          actions: {
            _Step: CallbackAction<_Step>(
              onInvoke: (s) {
                if (s.toEnd) {
                  _set(s.direction > 0 ? widget.max : widget.min, end: true);
                } else {
                  _nudge(s.direction * (s.page ? page : _keyStep));
                }
                return null;
              },
            ),
          },
          child: Listener(
            onPointerSignal: (e) {
              if (_enabled && e is PointerScrollEvent && e.scrollDelta.dy != 0) {
                GestureBinding.instance.pointerSignalResolver.register(e, (_) => _nudge(e.scrollDelta.dy < 0 ? _keyStep : -_keyStep));
              }
            },
            child: !showLabelRow
                ? control
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: label != null && !widget.hideLabel
                                ? Text(label, style: HeroType.textSmStrong.copyWith(color: hero.text))
                                : const SizedBox.shrink(),
                          ),
                          if (widget.valueLabel != null)
                            Text(
                              widget.valueLabel!,
                              style: HeroType.textSm.copyWith(color: hero.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
                            ),
                        ],
                      ),
                      // No gap: the 44 target centres the track, which leaves 18 above it.
                      control,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _Step extends Intent {
  final int direction;
  final bool page;
  final bool toEnd;
  const _Step(this.direction, {this.page = false, this.toEnd = false});
}
