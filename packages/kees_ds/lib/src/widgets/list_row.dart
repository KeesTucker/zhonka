import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'card.dart';
import 'choice_row.dart';
import 'press.dart';

/// Leading slot width so leading icons line up down a group, and the hairline knows where the title starts.
const double _leadingSlot = HeroSpacing.s6;

/// A full-width row: open something (navigation), show a value (static) or choose (choice) (list-row.md).
class HListRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;

  /// A destructive action row ("Close account", "Discard note"): danger text, no caret.
  final bool destructive;

  /// Title in `moss600`, for add rows ("Add people").
  final bool accent;

  /// Choice rows stand alone with a border; null for navigation and static rows.
  final bool? selected;
  final bool multiple;

  const HListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.destructive = false,
    this.accent = false,
  }) : selected = null,
       multiple = false;

  /// A choice row: leading (avatar or icon), title, subtitle, and a radio or check marker trailing.
  /// It draws on the same bordered row as `HCheckbox.row` and `HRadio.row`; prefer those in forms.
  const HListRow.choice({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    required bool this.selected,
    this.multiple = false,
    this.onTap,
    this.enabled = true,
  }) : trailing = null,
       destructive = false,
       accent = false;

  bool get hasLeading => icon != null || leading != null;
  bool get _isChoice => selected != null;

  /// Where the hairline under this row starts, so it lines up with the title.
  double get dividerInset => HeroSpacing.s4 + (hasLeading && leading == null ? _leadingSlot + HeroSpacing.s3 : 0);

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final tap = enabled ? onTap : null;
    if (_isChoice) {
      return ChoiceRow(
        title: title,
        subtitle: subtitle,
        leading: leading ?? (icon == null ? null : ChoiceRowIcon(icon!)),
        markTrailing: true,
        selected: selected!,
        onTap: tap,
        checked: selected,
        inMutuallyExclusiveGroup: multiple ? null : true,
        mark: (_) => HChoiceMarker(selected: selected!, multiple: multiple),
      );
    }
    final titleColor = destructive ? hero.dangerText : (accent ? hero.moss600 : hero.text);
    return Opacity(
      opacity: enabled ? 1 : hero.opacityDisabled,
      child: HPressable(
        onTap: tap,
        // A static row is not a button (list-row.md, "Accessibility").
        button: tap != null,
        semanticLabel: subtitle == null ? title : '$title, $subtitle',
        builder: (context, s) {
          final hero = HeroTheme.of(context);
          final row = Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: HeroSpacing.s3)]
              else if (icon != null) ...[
                SizedBox(
                  width: _leadingSlot,
                  child: Icon(icon, size: HeroIconSize.md, color: destructive ? hero.dangerIcon : (accent ? hero.moss600 : hero.textMuted)),
                ),
                const SizedBox(width: HeroSpacing.s3),
              ],
              Expanded(
                // The row's label already says the title and subtitle; without this they are read twice.
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: HeroType.textSmStrong.copyWith(color: titleColor), maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!, style: HeroType.textXs.copyWith(color: hero.textMuted), maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                    ],
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: HeroSpacing.s3), trailing!]
              else if (tap != null && !destructive) ...[
                const SizedBox(width: HeroSpacing.s3),
                Icon(PhosphorIconsRegular.caretRight, size: HeroIconSize.sm, color: hero.textMuted),
              ],
            ],
          );
          final padded = ConstrainedBox(
            constraints: const BoxConstraints(minHeight: HeroSpacing.s12 + HeroSpacing.s1),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s4, vertical: HeroSpacing.s3), child: Align(alignment: Alignment.centerLeft, child: row)),
          );
          return AnimatedContainer(
            duration: HeroMotion.dash,
            color: s.pressed || s.hovered ? hero.surfaceHover : null,
            child: padded,
          );
        },
      ),
    );
  }
}

/// The radio (single) or check (multiple) marker on a choice row: an empty 22 ring at rest, a filled check when on.
class HChoiceMarker extends StatelessWidget {
  final bool selected;
  final bool multiple;
  const HChoiceMarker({super.key, required this.selected, this.multiple = false});

  static const double _size = HeroSpacing.s5 + 2;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    if (selected) {
      return SizedBox.square(
        dimension: _size,
        child: Icon(multiple ? PhosphorIconsFill.checkSquare : PhosphorIconsFill.checkCircle, size: _size, color: hero.moss600),
      );
    }
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: multiple ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: multiple ? BorderRadius.circular(HeroRadius.rMd) : null,
        border: Border.all(color: hero.borderControl, width: 1.5),
      ),
    );
  }
}

/// Rows that belong together in one app card, divided by hairlines inset to the title (list-row.md, "Surface").
/// An optional [header] (a section header) is the first row, padded 16 / 16 / 4.
class HListGroup extends StatelessWidget {
  final List<Widget> children;
  final Widget? header;

  const HListGroup({super.key, required this.children, this.header});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final rows = <Widget>[];
    if (header != null) {
      rows.add(Padding(padding: const EdgeInsets.fromLTRB(HeroSpacing.s4, HeroSpacing.s4, HeroSpacing.s4, HeroSpacing.s1), child: header));
    }
    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      rows.add(child);
      if (i < children.length - 1) {
        final inset = child is HListRow ? child.dividerInset : HeroSpacing.s4;
        rows.add(Padding(padding: EdgeInsets.only(left: inset), child: Container(height: 1, color: hero.border)));
      }
    }
    return Container(
      decoration: HCard.decoration(hero),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
    );
  }
}

/// The label above a group: `titleSm`, `textMuted`, sentence case, counts after a middle dot (list-row.md).
class HListHeader extends StatelessWidget {
  final String label;
  final String? count;
  final List<Widget> actions;
  final Color? color;
  final IconData? icon;

  const HListHeader({super.key, required this.label, this.count, this.actions = const [], this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final c = color ?? hero.textMuted;
    return Semantics(
      header: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: HeroSpacing.s8),
        child: Row(
          children: [
            if (icon != null) ...[Icon(icon, size: HeroIconSize.sm, color: c), const SizedBox(width: HeroSpacing.s2)],
            Expanded(child: Text(count == null ? label : '$label · $count', style: HeroType.titleSm.copyWith(color: c))),
            ...actions,
          ],
        ),
      ),
    );
  }
}
