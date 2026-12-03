import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'choice_row.dart';
import 'field_frame.dart';
import 'press.dart';

/// Which end of a choice row the control sits at (list-row.md "Kinds", SEN's `HChoiceRow`): checkbox and
/// radio lead, a switch trails.
enum HChoiceMarkSide { leading, trailing }

/// How [HRadioGroup] draws its options: bare controls, or bordered choice rows 8 apart (list-row.md "Surface").
enum HChoiceAppearance { plain, row }

Widget? _leadingOf(Widget? leading, IconData? icon) => leading ?? (icon == null ? null : ChoiceRowIcon(icon));

/// The 20px box and circle (checkbox.md, radio.md).
const double _mark = HeroSpacing.s5;

/// The tick and dash inside the 20px box. No icon token this small: web draws a 12px mark, and Phosphor's
/// glyph carries its own padding, so 14 draws the same tick (checkbox.md "white tick").
const double _glyph = 14;

/// Switch geometry (switch.md): 40 x 24 track, 20 thumb, which leaves a 2 inset and a 16 slide.
const double _trackWidth = HeroSpacing.s10;
const double _trackHeight = HeroSpacing.s6;
const double _thumb = HeroSpacing.s5;

/// One `textSm` line: the control centres on the label's first line, as on web.
final double _line = HeroType.textSm.fontSize! * HeroType.textSm.height!;

Color _fill(HeroPalette hero, bool on, bool hovered) => on ? (hovered ? hero.primaryHover : hero.primary) : hero.bg;

Color _ring(HeroPalette hero, bool on, bool hovered, bool hasError) =>
    on ? _fill(hero, true, hovered) : (hasError ? hero.borderDanger : (hovered ? hero.borderControlHover : hero.borderControl));

/// The bare checkbox box (checkbox.md), drawn from its state: no gestures, no semantics. For rows that draw
/// their own control, e.g. `HListRow(trailing: HCheckboxMark(value: on))`.
class HCheckboxMark extends StatelessWidget {
  /// On, off, or null for mixed.
  final bool? value;
  final bool hovered;
  final bool focused;
  final bool hasError;

  const HCheckboxMark({super.key, required this.value, this.hovered = false, this.focused = false, this.hasError = false});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final on = value != false;
    return AnimatedContainer(
      duration: HeroMotion.dash,
      curve: HeroMotion.easeStandard,
      width: _mark,
      height: _mark,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _fill(hero, on, hovered),
        borderRadius: BorderRadius.circular(HeroRadius.rSm),
        border: Border.all(color: _ring(hero, on, hovered, hasError)),
        boxShadow: focused ? heroFocusRing(hero.bg, hero.focusRing) : null,
      ),
      child: on ? Icon(value == null ? PhosphorIconsBold.minus : PhosphorIconsBold.check, size: _glyph, color: hero.textOnPrimary) : null,
    );
  }
}

/// The bare radio circle (radio.md): on is `primary` with an 8px `text-on-primary` dot. No gestures, no semantics.
class HRadioMark extends StatelessWidget {
  final bool selected;
  final bool hovered;
  final bool focused;
  final bool hasError;

  const HRadioMark({super.key, required this.selected, this.hovered = false, this.focused = false, this.hasError = false});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return AnimatedContainer(
      duration: HeroMotion.dash,
      curve: HeroMotion.easeStandard,
      width: _mark,
      height: _mark,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _fill(hero, selected, hovered),
        shape: BoxShape.circle,
        border: Border.all(color: _ring(hero, selected, hovered, hasError)),
        boxShadow: focused ? heroFocusRing(hero.bg, hero.focusRing) : null,
      ),
      child: selected
          ? Container(width: HeroSpacing.s2, height: HeroSpacing.s2, decoration: BoxDecoration(color: hero.textOnPrimary, shape: BoxShape.circle))
          : null,
    );
  }
}

/// The bare switch (switch.md): 40 x 24 track, 20px `knob` thumb with `shadow-rest` that slides 16.
/// No gestures, no semantics; `HListRow(trailing: HSwitchTrack(value: on), onTap: toggle)` on a settings row.
class HSwitchTrack extends StatelessWidget {
  final bool value;
  final bool hovered;
  final bool focused;

  const HSwitchTrack({super.key, required this.value, this.hovered = false, this.focused = false});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final track = value ? _fill(hero, true, hovered) : (hovered ? hero.borderControlHover : hero.borderControl);
    return AnimatedContainer(
      duration: HeroMotion.dash,
      curve: HeroMotion.easeStandard,
      width: _trackWidth,
      height: _trackHeight,
      padding: const EdgeInsets.all((_trackHeight - _thumb) / 2),
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(HeroRadius.rFull),
        boxShadow: focused ? heroFocusRing(hero.bg, hero.focusRing) : null,
      ),
      child: AnimatedAlign(
        duration: reduce ? Duration.zero : HeroMotion.dash,
        curve: HeroMotion.easeStandard,
        alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Container(
          width: _thumb,
          height: _thumb,
          decoration: BoxDecoration(color: hero.knob, shape: BoxShape.circle, boxShadow: hero.shadowRest),
        ),
      ),
    );
  }
}

/// The shared tap target for Checkbox, Radio and Switch: control, 12 gap, label and description.
/// The whole label toggles; the row is at least 44 tall; keyboard focus shows the ring on the control.
class _ChoiceTile extends StatefulWidget {
  final String label;
  final String? description;
  final VoidCallback? onTap;
  final double markHeight;
  final Widget Function(bool hovered, bool focused) mark;
  final bool? checked;
  final bool? mixed;
  final bool? toggled;
  final bool? inMutuallyExclusiveGroup;

  const _ChoiceTile({
    required this.label,
    this.description,
    this.onTap,
    required this.markHeight,
    required this.mark,
    this.checked,
    this.mixed,
    this.toggled,
    this.inMutuallyExclusiveGroup,
  });

  @override
  State<_ChoiceTile> createState() => _ChoiceTileState();
}

class _ChoiceTileState extends State<_ChoiceTile> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final enabled = widget.onTap != null;
    final description = widget.description;
    final hasDescription = description != null && description.isNotEmpty;
    final slot = math.max(_line, widget.markHeight);
    return Semantics(
      container: true,
      excludeSemantics: true,
      enabled: enabled,
      checked: widget.checked,
      mixed: widget.mixed,
      toggled: widget.toggled,
      inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
      label: hasDescription ? '${widget.label}, $description' : widget.label,
      onTap: widget.onTap,
      child: Opacity(
        opacity: enabled ? 1 : hero.opacityDisabled,
        child: FocusableActionDetector(
          enabled: enabled,
          mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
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
            excludeFromSemantics: true,
            onTap: widget.onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: HeroSpacing.targetMin),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: slot, child: Center(child: widget.mark(_hovered && enabled, _focused && enabled))),
                    const SizedBox(width: HeroSpacing.s3),
                    Flexible(
                      child: Padding(
                        padding: EdgeInsets.only(top: (slot - _line) / 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(widget.label, style: HeroType.textSm.copyWith(color: hero.text)),
                            if (hasDescription) ...[
                              // web's gap-0.5 between label and description.
                              const SizedBox(height: HeroSpacing.s1 / 2),
                              Text(description, style: HeroType.textSm.copyWith(color: hero.textMuted)),
                            ],
                          ],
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
    );
  }
}

/// An on/off choice saved with a form, or one of several independent choices (checkbox.md).
/// With [tristate], a null [value] draws mixed (a parent over a list where some are on); tapping mixed turns it on.
class HCheckbox extends StatelessWidget {
  final bool? value;

  /// Null disables the whole control.
  final ValueChanged<bool?>? onChanged;
  final String label;
  final String? description;
  final bool tristate;

  /// Ring in `borderDanger`; the message goes on the Fieldset.
  final bool hasError;

  /// Row form only: an icon or avatar before the label, and which end the box sits at.
  final Widget? leading;
  final IconData? icon;
  final HChoiceMarkSide markSide;
  final bool _row;

  const HCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.description,
    this.tristate = false,
    this.hasError = false,
  }) : leading = null,
       icon = null,
       markSide = HChoiceMarkSide.leading,
       _row = false,
       assert(tristate || value != null, 'A null value (mixed) needs tristate: true');

  /// The choice-row form (list-row.md): a bordered row, tinted when on, red with [hasError]; the whole row toggles.
  const HCheckbox.row({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.description,
    this.tristate = false,
    this.hasError = false,
    this.leading,
    this.icon,
    this.markSide = HChoiceMarkSide.leading,
  }) : _row = true,
       assert(tristate || value != null, 'A null value (mixed) needs tristate: true');

  VoidCallback? get _toggle => onChanged == null ? null : () => onChanged!(value != true);

  @override
  Widget build(BuildContext context) => _row
      ? ChoiceRow(
          title: label,
          subtitle: description,
          leading: _leadingOf(leading, icon),
          markTrailing: markSide == HChoiceMarkSide.trailing,
          selected: value == true,
          hasError: hasError,
          onTap: _toggle,
          checked: value == true,
          mixed: tristate ? value == null : null,
          mark: (hovered) => HCheckboxMark(value: value, hovered: hovered, hasError: hasError),
        )
      : _ChoiceTile(
          label: label,
          description: description,
          onTap: _toggle,
          markHeight: _mark,
          checked: value == true,
          mixed: tristate ? value == null : null,
          mark: (hovered, focused) => HCheckboxMark(value: value, hovered: hovered, focused: focused, hasError: hasError),
        );
}

/// One option of a radio group (radio.md). Use inside [HRadioGroup], which owns the value; on its own only
/// where a row draws a group of its own.
class HRadio<T> extends StatelessWidget {
  final T value;
  final T? groupValue;

  /// Null disables the option.
  final ValueChanged<T>? onChanged;
  final String label;

  /// Explains the consequence ("Students and whānau in Room 7").
  final String? description;
  final bool hasError;

  /// Row form only: an icon or avatar before the label, and which end the circle sits at.
  final Widget? leading;
  final IconData? icon;
  final HChoiceMarkSide markSide;
  final bool _row;

  const HRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.label,
    this.description,
    this.hasError = false,
  }) : leading = null,
       icon = null,
       markSide = HChoiceMarkSide.leading,
       _row = false;

  /// The choice-row form (list-row.md): a bordered row, tinted when chosen, red with [hasError].
  /// [HRadioGroup] draws these with `appearance: HChoiceAppearance.row`.
  const HRadio.row({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.label,
    this.description,
    this.hasError = false,
    this.leading,
    this.icon,
    this.markSide = HChoiceMarkSide.leading,
  }) : _row = true;

  bool get _selected => value == groupValue;

  VoidCallback? get _pick => onChanged == null
      ? null
      : () {
          if (!_selected) onChanged!(value);
        };

  @override
  Widget build(BuildContext context) => _row
      ? ChoiceRow(
          title: label,
          subtitle: description,
          leading: _leadingOf(leading, icon),
          markTrailing: markSide == HChoiceMarkSide.trailing,
          selected: _selected,
          hasError: hasError,
          onTap: _pick,
          checked: _selected,
          inMutuallyExclusiveGroup: true,
          mark: (hovered) => HRadioMark(selected: _selected, hovered: hovered, hasError: hasError),
        )
      : _ChoiceTile(
          label: label,
          description: description,
          onTap: _pick,
          markHeight: _mark,
          checked: _selected,
          inMutuallyExclusiveGroup: true,
          mark: (hovered, focused) => HRadioMark(selected: _selected, hovered: hovered, focused: focused, hasError: hasError),
        );
}

/// One choice from 2 to 5 options, all visible (radio.md): an [HFieldset] that owns the label, helper,
/// error and value. Takes part in a `Form`: [validator] runs on save and after the first change.
class HRadioGroup<T> extends StatelessWidget {
  final String label;
  final bool hideLabel;
  final bool optional;
  final String? helper;

  /// Shown instead of the validator's message when given.
  final String? error;

  /// Only for 2 or 3 short options ("Yes / No"). Ignored by the row appearance, whose rows are full width.
  final bool horizontal;

  /// Bare radios, or bordered choice rows 8 apart (list-row.md). Rows show each option's icon.
  final HChoiceAppearance appearance;
  final List<HOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final String? Function(T?)? validator;
  final bool enabled;

  const HRadioGroup({
    super.key,
    required this.label,
    this.hideLabel = false,
    this.optional = false,
    this.helper,
    this.error,
    this.horizontal = false,
    this.appearance = HChoiceAppearance.plain,
    required this.options,
    this.value,
    this.onChanged,
    this.validator,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) => FormField<T>(
    initialValue: value,
    // Validates the controlled value, so the form never holds a stale copy.
    validator: validator == null ? null : (_) => validator!(value),
    enabled: enabled,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    builder: (field) {
      final message = error ?? field.errorText;
      final hasError = message != null && message.isNotEmpty;
      final active = enabled && onChanged != null;
      final rows = appearance == HChoiceAppearance.row;
      ValueChanged<T>? change(HOption<T> o) => active && o.enabled
          ? (v) {
              field.didChange(v);
              onChanged!(v);
            }
          : null;
      return HFieldset(
        label: label,
        hideLabel: hideLabel,
        optional: optional,
        helper: helper,
        error: message,
        horizontal: horizontal && !rows,
        children: [
          for (final (i, o) in options.indexed)
            if (rows) ...[
              // Bordered rows need the gap the 44 hit area gives bare radios (field_frame.dart, HFieldset).
              if (i > 0 || !hideLabel) const SizedBox(height: HeroSpacing.s2),
              HRadio<T>.row(value: o.value, groupValue: value, label: o.label, description: o.description, icon: o.icon, hasError: hasError, onChanged: change(o)),
            ] else
              HRadio<T>(value: o.value, groupValue: value, label: o.label, description: o.description, hasError: hasError, onChanged: change(o)),
        ],
      );
    },
  );
}

/// A setting that takes effect immediately (switch.md). If it needs a Save button, it is an [HCheckbox].
/// The label says what is on ("Show attendance to whānau"); the whole row toggles.
class HSwitch extends StatelessWidget {
  final bool value;

  /// Null disables the whole control.
  final ValueChanged<bool>? onChanged;
  final String label;

  /// The consequence, on a settings row ("Families see this in the app").
  final String? description;

  /// Row form only: a `borderDanger` border, an icon or avatar before the label, and which end the switch sits at.
  final bool hasError;
  final Widget? leading;
  final IconData? icon;
  final HChoiceMarkSide markSide;
  final bool _row;

  const HSwitch({super.key, required this.value, required this.onChanged, required this.label, this.description})
    : hasError = false,
      leading = null,
      icon = null,
      markSide = HChoiceMarkSide.trailing,
      _row = false;

  /// The choice-row form (list-row.md): a bordered row with the switch trailing; the whole row toggles.
  /// The border stays quiet when on (the track already says so, as SEN), so a settings list does not read as all selected.
  const HSwitch.row({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.description,
    this.hasError = false,
    this.leading,
    this.icon,
    this.markSide = HChoiceMarkSide.trailing,
  }) : _row = true;

  VoidCallback? get _toggle => onChanged == null ? null : () => onChanged!(!value);

  @override
  Widget build(BuildContext context) => _row
      ? ChoiceRow(
          title: label,
          subtitle: description,
          leading: _leadingOf(leading, icon),
          markTrailing: markSide == HChoiceMarkSide.trailing,
          hasError: hasError,
          onTap: _toggle,
          toggled: value,
          mark: (hovered) => HSwitchTrack(value: value, hovered: hovered),
        )
      : _ChoiceTile(
          label: label,
          description: description,
          onTap: _toggle,
          markHeight: _trackHeight,
          toggled: value,
          mark: (hovered, focused) => HSwitchTrack(value: value, hovered: hovered, focused: focused),
        );
}
