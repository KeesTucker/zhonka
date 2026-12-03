import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'press.dart';

/// Internal: not exported from kees_ds.dart. The bordered choice row (list-row.md, "Surface") that
/// `HCheckbox.row`, `HRadio.row`, `HSwitch.row` and `HListRow.choice` draw on, as SEN's controls draw on
/// `HChoiceRow`: [leading], title and subtitle, and the [mark] at either end. The whole row is one target
/// and reads as one node, the subtitle part of the label (list-row.md, "Accessibility").
class ChoiceRow extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// An icon or avatar before the text (after a leading mark).
  final Widget? leading;

  /// The control, drawn from the row's hover.
  final Widget Function(bool hovered) mark;
  final bool markTrailing;

  /// `surfaceSelected` and a `moss600` border.
  final bool selected;

  /// A `borderDanger` border; wins over [selected].
  final bool hasError;

  /// Null disables the row.
  final VoidCallback? onTap;

  final bool? checked;
  final bool? mixed;
  final bool? toggled;
  final bool? inMutuallyExclusiveGroup;

  const ChoiceRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    required this.mark,
    this.markTrailing = false,
    this.selected = false,
    this.hasError = false,
    this.onTap,
    this.checked,
    this.mixed,
    this.toggled,
    this.inMutuallyExclusiveGroup,
  });

  /// Rest, hover and press, selected and error (list-row.md "Surface", on the app card surface of card.md).
  static BoxDecoration decoration(HeroPalette hero, {bool selected = false, bool hasError = false, bool pressed = false, bool focused = false}) => BoxDecoration(
    color: selected ? hero.surfaceSelected : (pressed ? hero.surfaceHover : hero.surface),
    borderRadius: BorderRadius.circular(HeroRadius.r2xl),
    border: Border.all(color: hasError ? hero.borderDanger : (selected ? hero.primary : hero.bg)),
    boxShadow: focused ? heroFocusRing(hero.bg, hero.focusRing) : null,
  );

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final enabled = onTap != null;
    final sub = subtitle;
    final hasSubtitle = sub != null && sub.isNotEmpty;
    return Semantics(
      container: true,
      excludeSemantics: true,
      enabled: enabled,
      checked: checked,
      mixed: mixed,
      toggled: toggled,
      inMutuallyExclusiveGroup: inMutuallyExclusiveGroup,
      label: hasSubtitle ? '$title, $sub' : title,
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : hero.opacityDisabled,
        child: HPressable(
          onTap: onTap,
          button: false,
          builder: (context, s) {
            final hero = HeroTheme.of(context);
            final control = mark(s.hovered && enabled);
            return AnimatedContainer(
              duration: HeroMotion.dash,
              curve: HeroMotion.easeStandard,
              constraints: const BoxConstraints(minHeight: HeroSpacing.s12),
              padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s4, vertical: HeroSpacing.s3),
              decoration: decoration(hero, selected: selected, hasError: hasError, pressed: s.pressed || s.hovered, focused: s.focused),
              child: Row(
                children: [
                  if (!markTrailing) ...[control, const SizedBox(width: HeroSpacing.s3)],
                  if (leading != null) ...[leading!, const SizedBox(width: HeroSpacing.s3)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: HeroType.textSm.copyWith(color: hero.text), maxLines: 2, overflow: TextOverflow.ellipsis),
                        if (hasSubtitle) ...[
                          const SizedBox(height: HeroSpacing.s1),
                          Text(sub, style: HeroType.textXs.copyWith(color: hero.textMuted), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ],
                      ],
                    ),
                  ),
                  if (markTrailing) ...[const SizedBox(width: HeroSpacing.s3), control],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The leading icon slot shared with HListRow: 24 wide so icons line up down a list.
class ChoiceRowIcon extends StatelessWidget {
  final IconData icon;
  const ChoiceRowIcon(this.icon, {super.key});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return SizedBox(width: HeroSpacing.s6, child: Icon(icon, size: HeroIconSize.md, color: hero.textMuted));
  }
}
