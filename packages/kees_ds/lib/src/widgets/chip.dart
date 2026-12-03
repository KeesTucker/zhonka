import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'crayon.dart';
import 'field_frame.dart';
import 'press.dart';

/// One size: 32 tall (chip.md "Size").
const double _height = HeroSpacing.s8;

/// The remove button on an input chip: the trailing 32 of the width, the full height (chip.md "Hit area").
const double _remove = HeroSpacing.s8;

/// An Avatar (24) sits 4 in from the pill's end, so it is concentric with the 32 pill.
const double _avatarInset = HeroSpacing.s1;

enum _Kind { filter, input }

/// A small control shaped like a label (chip.md): a `filter` to toggle, or with [HChip.input] a chosen value
/// with its own remove button. If it cannot be tapped it is not a Chip: use Badge or Tag.
class HChip extends StatelessWidget {
  final String label;
  final IconData? icon;

  /// An Avatar at `sm` (24), for staff and family pickers.
  final Widget? avatar;

  /// Tabular figures after the label ("Concern 3"); read as "Concern, 3".
  final int? count;
  final bool selected;

  /// A crayon for category filters: selected becomes `crayon100` fill, `crayon700` border and label.
  final HCrayon? accent;

  /// Null disables a filter chip.
  final VoidCallback? onTap;

  /// Null disables an input chip.
  final VoidCallback? onRemove;
  final String? semanticLabel;
  final _Kind _kind;

  const HChip({
    super.key,
    required this.label,
    this.icon,
    this.avatar,
    this.count,
    this.selected = false,
    this.accent,
    this.onTap,
    this.semanticLabel,
  }) : onRemove = null,
       _kind = _Kind.filter;

  /// A chosen value with a remove button ("Aroha Ngata x"). The chip is text; only the `X` is a button.
  const HChip.input({super.key, required this.label, this.icon, this.avatar, required this.onRemove, this.semanticLabel})
    : count = null,
      selected = false,
      accent = null,
      onTap = null,
      _kind = _Kind.input;

  @override
  Widget build(BuildContext context) => _kind == _Kind.input ? _InputChip(chip: this) : _filter(HeroTheme.of(context));

  Widget _filter(HeroPalette hero) {
    final enabled = onTap != null;
    final n = count;
    // The slop wraps everything, so no ancestor inside the chip clips the extended target.
    return _HitSlop(
      child: Opacity(
        opacity: enabled ? 1 : hero.opacityDisabled,
        child: HPressable(
          onTap: onTap,
          selected: selected,
          semanticLabel: semanticLabel ?? (n == null ? label : '$label, $n'),
          builder: (context, s) {
            final hero = HeroTheme.of(context);
            final a = accent;
            final Color fill;
            final Color border;
            final Color text;
            if (selected) {
              fill = a?.of(hero).c100 ?? hero.surfaceSelected;
              border = a?.of(hero).c700 ?? hero.moss600;
              text = a?.of(hero).c700 ?? hero.moss700;
            } else {
              fill = s.pressed ? hero.surfacePressed : (s.hovered ? hero.surfaceHover : hero.bg);
              border = hero.borderStrong;
              text = hero.textMuted;
            }
            // A selected filter with no leading icon shows Check: the "on" marker (kept from SEN). Bold, not fill: Phosphor's fill check is a filled square.
            final Widget? lead = avatar ??
                (icon != null
                    ? Icon(icon, size: HeroIconSize.sm, color: text)
                    : (selected ? Icon(PhosphorIconsBold.check, size: HeroIconSize.sm, color: text) : null));
            return ExcludeSemantics(
              child: _Pill(
                fill: fill,
                border: border,
                focused: s.focused,
                start: avatar != null ? _avatarInset : HeroSpacing.s3,
                end: HeroSpacing.s3,
                children: [
                  if (lead != null) ...[lead, const SizedBox(width: HeroSpacing.s1)],
                  Text(label, maxLines: 1, style: HeroType.textSmStrong.copyWith(color: text)),
                  if (n != null) ...[
                    const SizedBox(width: HeroSpacing.s1),
                    Text(
                      '$n',
                      style: HeroType.textSm.copyWith(color: hero.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The pill every chip draws: 32 tall, `rFull`, 1px border in every state, 4 between parts.
class _Pill extends StatelessWidget {
  final Color fill;
  final Color border;
  final bool focused;
  final double start;
  final double end;
  final List<Widget> children;

  const _Pill({required this.fill, required this.border, required this.focused, required this.start, required this.end, required this.children});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return AnimatedContainer(
      duration: HeroMotion.dash,
      curve: HeroMotion.easeStandard,
      height: _height,
      padding: EdgeInsetsDirectional.only(start: start, end: end),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(HeroRadius.rFull),
        border: Border.all(color: border),
        boxShadow: focused ? heroFocusRing(hero.bg, hero.focusRing) : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// The input chip: static text plus a remove button that presses the whole chip (darker fill, press shrink).
class _InputChip extends StatefulWidget {
  final HChip chip;
  const _InputChip({required this.chip});

  @override
  State<_InputChip> createState() => _InputChipState();
}

class _InputChipState extends State<_InputChip> {
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;
  int _sequence = 0;
  DateTime _pressedAt = DateTime.now();
  double _longest = 0;

  // The same press as HPressable (button.md "States"), owned here because only the remove part answers it.
  void _down() {
    _sequence++;
    _pressedAt = DateTime.now();
    _longest = context.size?.longestSide ?? 0;
    HapticFeedback.selectionClick();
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
    final hero = HeroTheme.of(context);
    final c = widget.chip;
    final onRemove = c.onRemove;
    final enabled = onRemove != null;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final fill = _pressed ? hero.surfacePressed : (_hovered ? hero.surfaceHover : hero.surface);
    final lead = c.avatar ?? (c.icon != null ? Icon(c.icon, size: HeroIconSize.sm, color: hero.text) : null);

    final remove = Semantics(
      button: true,
      enabled: enabled,
      label: 'Remove ${c.label}',
      onTap: onRemove,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            onRemove?.call();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onRemove,
          onTapDown: enabled ? (_) => _down() : null,
          onTapUp: enabled ? (_) => _up() : null,
          onTapCancel: enabled ? _up : null,
          child: SizedBox(
            width: _remove,
            height: double.infinity,
            child: Center(child: Icon(PhosphorIconsRegular.x, size: HeroIconSize.sm, color: hero.textMuted)),
          ),
        ),
      ),
    );

    // The remove button reaches 44 wide past the chip's end, and 44 tall.
    return _HitSlop(
      end: HeroSpacing.targetMin - _remove,
      child: Opacity(
        opacity: enabled ? 1 : hero.opacityDisabled,
        child: AnimatedScale(
          scale: _pressed && !reduce ? HeroMotion.pressScale(_longest) : 1.0,
          duration: _pressed ? HeroMotion.pressIn : HeroMotion.pressOut,
          curve: _pressed ? HeroMotion.pressEaseIn : HeroMotion.pressEaseOut,
          child: _Pill(
            fill: fill,
            border: hero.border,
            focused: _focused,
            start: c.avatar != null ? _avatarInset : HeroSpacing.s3,
            end: 0,
            children: [
              if (lead != null) ...[lead, const SizedBox(width: HeroSpacing.s1)],
              Text(c.label, semanticsLabel: c.semanticLabel, maxLines: 1, style: HeroType.textSmStrong.copyWith(color: hero.text)),
              remove,
            ],
          ),
        ),
      ),
    );
  }
}

/// Extends a chip's hit area to 44 tall (and [end] past its trailing edge) without changing its layout, so
/// wrapped rows keep 8 between them (chip.md "Hit area"). The touch goes to the nearest point inside the chip,
/// so the part under the finger (label or remove) answers.
class _HitSlop extends SingleChildRenderObjectWidget {
  final double end;
  const _HitSlop({this.end = 0, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderHitSlop(end, Directionality.maybeOf(context) ?? TextDirection.ltr);

  @override
  void updateRenderObject(BuildContext context, _RenderHitSlop renderObject) => renderObject
    ..end = end
    ..direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
}

class _RenderHitSlop extends RenderProxyBox {
  double end;
  TextDirection direction;
  _RenderHitSlop(this.end, this.direction);

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null || size.isEmpty) return false;
    final dy = math.max(0.0, (HeroSpacing.targetMin - size.height) / 2);
    final ltr = direction == TextDirection.ltr;
    final area = Rect.fromLTRB(ltr ? 0 : -end, -dy, size.width + (ltr ? end : 0), size.height + dy);
    if (!area.contains(position)) return false;
    final inside = Offset(position.dx.clamp(0.0, size.width - 1), position.dy.clamp(0.0, size.height - 1));
    if (!child.hitTest(result, position: inside)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}

/// One chip in an [HChipGroup].
class HChipOption<T> {
  final T value;
  final String label;
  final IconData? icon;
  final Widget? avatar;
  final int? count;
  final HCrayon? accent;
  final bool enabled;

  const HChipOption({required this.value, required this.label, this.icon, this.avatar, this.count, this.accent, this.enabled = true});
}

/// Filter chips in a wrap, 8 between chips and rows, inside the field frame (chip.md "Groups").
/// Multiple selection by default; [single] for filters where tapping the selected chip clears it.
/// Takes part in a `Form`: [validator] (e.g. `HValidators.requiredSet`) runs on save and after the first change.
class HChipGroup<T> extends StatelessWidget {
  final String label;
  final bool hideLabel;
  final bool optional;
  final String? helper;

  /// Shown instead of the validator's message when given.
  final String? error;
  final String? Function(Set<T>?)? validator;
  final List<HChipOption<T>> options;
  final Set<T> selected;

  /// Null disables the group.
  final ValueChanged<Set<T>>? onChanged;
  final bool single;

  const HChipGroup({
    super.key,
    required this.label,
    this.hideLabel = false,
    this.optional = false,
    this.helper,
    this.error,
    this.validator,
    required this.options,
    required this.selected,
    this.onChanged,
    this.single = false,
  });

  Set<T> _toggle(T value) {
    if (single) return selected.contains(value) ? <T>{} : <T>{value};
    return selected.contains(value) ? ({...selected}..remove(value)) : {...selected, value};
  }

  @override
  Widget build(BuildContext context) => FormField<Set<T>>(
    initialValue: selected,
    // Validates the controlled value, so the form never holds a stale copy.
    validator: validator == null ? null : (_) => validator!(selected),
    enabled: onChanged != null,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    builder: (field) => HFieldFrame(
      label: label,
      hideLabel: hideLabel,
      optional: optional,
      helper: helper,
      error: error ?? field.errorText,
      child: Wrap(
        spacing: HeroSpacing.s2,
        runSpacing: HeroSpacing.s2,
        children: [
          for (final o in options)
            HChip(
              label: o.label,
              icon: o.icon,
              avatar: o.avatar,
              count: o.count,
              accent: o.accent,
              selected: selected.contains(o.value),
              onTap: onChanged != null && o.enabled
                  ? () {
                      final next = _toggle(o.value);
                      field.didChange(next);
                      onChanged!(next);
                    }
                  : null,
            ),
        ],
      ),
    ),
  );
}
