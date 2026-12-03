import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'press.dart';

/// Field sizes on touch (text-field.md, Flutter): `lg` (48) on phones, `md` (40) where a pointer is primary.
/// `sm` is not offered on touch.
enum HFieldSize { md, lg }

/// Outlined for forms; filled for search and toolbars, where a ring would add noise (search.md).
enum HFieldAppearance { outlined, filled }

/// One option in a list-like choice: HSelect and HRadioGroup share it, so a list can move between
/// them as it grows past five options (radio.md, select.md).
class HOption<T> {
  final T value;
  final String label;

  /// One line under the label: explains the consequence (radio.md) or adds detail (a select row).
  final String? description;
  final IconData? icon;
  final bool enabled;

  const HOption({required this.value, required this.label, this.description, this.icon, this.enabled = true});
}

/// The frame every labelled input shares (text-field.md): label row, the control, then helper or error.
/// Used by HTextField, HTextarea, HSelect, HSearch and HChipGroup.
class HFieldFrame extends StatelessWidget {
  final String label;
  final bool hideLabel;
  final bool optional;
  final String? helper;
  final String? error;

  /// The live "12 / 500" counter on the right of the helper row (textarea.md).
  final Widget? counter;
  final Widget child;

  const HFieldFrame({
    super.key,
    required this.label,
    this.hideLabel = false,
    this.optional = false,
    this.helper,
    this.error,
    this.counter,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final message = HFieldMessage(helper: helper, error: error, counter: counter);
    return Semantics(
      container: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!hideLabel) ...[HFieldLabel(label: label, optional: optional), const SizedBox(height: HeroSpacing.s2)],
          child,
          if (message.isNotEmpty) ...[const SizedBox(height: HeroSpacing.s2), message],
        ],
      ),
    );
  }
}

/// The label row: `textSmStrong` label, "Optional" on the right in `textMuted` (text-field.md).
/// Hero marks optional fields, not required ones.
class HFieldLabel extends StatelessWidget {
  final String label;
  final bool optional;
  const HFieldLabel({super.key, required this.label, this.optional = false});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return ExcludeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(label, style: HeroType.textSmStrong.copyWith(color: hero.text))),
          if (optional) ...[
            const SizedBox(width: HeroSpacing.s4),
            Text('Optional', style: HeroType.textSm.copyWith(color: hero.textMuted)),
          ],
        ],
      ),
    );
  }
}

/// Helper or error under a control, with an optional counter on the right. The error replaces the helper:
/// `WarningCircle` fill in `dangerIcon` plus `textSm` in `dangerText` (text-field.md).
class HFieldMessage extends StatelessWidget {
  final String? helper;
  final String? error;
  final Widget? counter;
  const HFieldMessage({super.key, this.helper, this.error, this.counter});

  bool get _hasError => error != null && error!.isNotEmpty;
  bool get _hasHelper => helper != null && helper!.isNotEmpty;
  bool get isNotEmpty => _hasError || _hasHelper || counter != null;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    if (!isNotEmpty) return const SizedBox.shrink();
    final Widget? text = _hasError
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                // Centres the 16 icon on the first 21px line of textSm.
                padding: const EdgeInsets.only(top: 2.5),
                child: Icon(PhosphorIconsFill.warningCircle, size: HeroIconSize.sm, color: hero.dangerIcon),
              ),
              const SizedBox(width: HeroSpacing.s1),
              Flexible(child: Text(error!, style: HeroType.textSm.copyWith(color: hero.dangerText))),
            ],
          )
        : (_hasHelper ? Text(helper!, style: HeroType.textSm.copyWith(color: hero.textMuted)) : null);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: text ?? const SizedBox.shrink()),
        if (counter != null) ...[const SizedBox(width: HeroSpacing.s4), counter!],
      ],
    );
  }
}

/// The visible box of a text-like control (text-field.md "States", search.md). Paints the fill, the 1px
/// border and the focus ring from the state it is given; the caller owns focus and hover.
class HFieldBox extends StatelessWidget {
  final Widget child;
  final HFieldAppearance appearance;
  final bool focused;
  final bool hovered;
  final bool hasError;
  final bool enabled;
  final EdgeInsetsGeometry padding;
  final double? minHeight;

  const HFieldBox({
    super.key,
    required this.child,
    this.appearance = HFieldAppearance.outlined,
    this.focused = false,
    this.hovered = false,
    this.hasError = false,
    this.enabled = true,
    this.padding = EdgeInsets.zero,
    this.minHeight,
  });

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final filled = appearance == HFieldAppearance.filled;
    final Color fill;
    final Color? border;
    if (filled) {
      // Filled: no ring at rest; hover chalk200; focus turns it into the outlined field (search.md).
      fill = focused ? hero.bg : (hovered && enabled ? hero.surfacePressed : hero.surfaceHover);
      border = hasError ? hero.borderDanger : (focused ? hero.borderFocus : null);
    } else if (!enabled) {
      fill = hero.surfaceDisabled;
      border = hero.border;
    } else {
      fill = hero.bg;
      border = hasError
          ? hero.borderDanger
          : (focused ? hero.borderFocus : (hovered ? hero.borderControlHover : hero.borderControl));
    }
    final box = AnimatedContainer(
      duration: HeroMotion.dash,
      curve: HeroMotion.easeStandard,
      constraints: BoxConstraints(minHeight: minHeight ?? 0),
      padding: padding,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(HeroRadius.rInput),
        // 1px in every state; only the colour changes. A transparent side keeps the filled box the same size.
        border: Border.all(color: border ?? fill),
        boxShadow: focused ? heroFocusRing(hero.bg, hero.focusRing) : null,
      ),
      child: child,
    );
    // The filled box already uses the disabled fill, so disabled dims instead (as web).
    return filled && !enabled ? Opacity(opacity: hero.opacityDisabled, child: box) : box;
  }
}

/// Height and padding per field size (text-field.md, "Sizes").
abstract final class HFieldMetrics {
  static double height(HFieldSize s) => s == HFieldSize.lg ? HeroSpacing.s12 : HeroSpacing.s10;
  static double paddingX(HFieldSize s) => s == HFieldSize.lg ? HeroSpacing.s4 : HeroSpacing.s3;
  static double icon(HFieldSize s) => s == HFieldSize.lg ? HeroIconSize.md : HeroIconSize.sm;
}

/// A labelled group of choices: checkboxes, radios, switches (checkbox.md "Groups", radio.md).
/// The group owns the legend, helper and error; group errors go here ("Choose at least one section").
class HFieldset extends StatelessWidget {
  final String label;
  final bool hideLabel;
  final bool optional;
  final String? helper;
  final String? error;

  /// Horizontal only for 2 or 3 short options ("Yes / No", radio.md).
  final bool horizontal;
  final List<Widget> children;

  const HFieldset({
    super.key,
    required this.label,
    this.hideLabel = false,
    this.optional = false,
    this.helper,
    this.error,
    this.horizontal = false,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final message = HFieldMessage(helper: helper, error: error);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Choice rows are at least 44 tall (the hit area), which already puts their 20px marks about 12 below
          // the legend and 24 apart, close to web's 12 gaps. So no extra gap here, or the list spreads to 56 a row.
          if (!hideLabel) HFieldLabel(label: label, optional: optional),
          if (horizontal)
            Wrap(spacing: HeroSpacing.s6, children: children)
          else
            ...children,
          if (message.isNotEmpty) ...[const SizedBox(height: HeroSpacing.s2), message],
        ],
      ),
    );
  }
}

/// Validators that compose, for any H* field's `validator` (text-field.md, "Validation"). Each takes the
/// message to show, which says what to do: `HValidators.required('Enter a session title')`.
abstract final class HValidators {
  static String? Function(String?) required(String message) =>
      (v) => (v == null || v.trim().isEmpty) ? message : null;

  static String? Function(String?) minLength(int length, String message) =>
      (v) => (v == null || v.trim().length < length) ? message : null;

  static String? Function(String?) email(String message) =>
      (v) => (v == null || v.isEmpty || RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) ? null : message;

  /// At least one chosen in a set (chip groups, checkbox groups).
  static String? Function(Set<T>?) requiredSet<T>(String message) =>
      (v) => (v == null || v.isEmpty) ? message : null;

  /// A value must be picked (select, radio group).
  static String? Function(T?) requiredValue<T>(String message) => (v) => v == null ? message : null;

  /// A consent checkbox that must be on.
  static String? Function(bool?) mustAccept(String message) => (v) => v == true ? null : message;

  /// The first message from [validators], in order.
  static String? Function(T?) all<T>(List<String? Function(T?)> validators) => (v) {
    for (final validate in validators) {
      final message = validate(v);
      if (message != null) return message;
    }
    return null;
  };
}
