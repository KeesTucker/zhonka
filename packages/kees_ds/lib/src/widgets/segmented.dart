import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';

enum HSegmentedSize { sm, md, lg }

enum HSegmentedTone { success, danger }

/// One option in an [HSegmented] or a `segmented` [HTabs].
class HSegmentedOption<T> {
  final T value;
  final String label;
  final IconData? icon;
  final HSegmentedTone? tone;

  /// A small colour dot before the label (the moment rating on the Polish boards). Board-only; see the worklog.
  final Color? dot;

  const HSegmentedOption({required this.value, required this.label, this.icon, this.tone, this.dot});
}

/// Geometry per size (segmented.md, "Sizes"). The thumb radius is the track radius less the inset.
class _Geo {
  final double height;
  final double inset;
  final double radius;
  final TextStyle label;
  final double icon;
  const _Geo(this.height, this.inset, this.radius, this.label, this.icon);

  static _Geo of(HSegmentedSize s) => switch (s) {
    HSegmentedSize.sm => const _Geo(HeroControl.sm, HeroControl.insetSm, HeroRadius.rXl, HeroType.textSmStrong, HeroIconSize.sm),
    HSegmentedSize.md => const _Geo(HeroControl.md, HeroControl.inset, HeroRadius.rButton, HeroType.textSmStrong, HeroIconSize.sm),
    HSegmentedSize.lg => const _Geo(HeroControl.lg, HeroControl.inset, HeroRadius.r2xl, HeroType.textBaseStrong, HeroIconSize.md),
  };
}

/// Pick one of two to four short options (segmented.md). One white thumb slides under the choice.
/// With [value] null nothing is chosen and there is no thumb. Tapping the chosen option again
/// calls [onCleared] when given (the SEN rating clears on a second tap).
class HSegmented<T> extends StatelessWidget {
  final List<HSegmentedOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final VoidCallback? onCleared;
  final HSegmentedSize size;
  final bool hasError;
  final String? semanticLabel;

  /// Tab semantics instead of radio semantics (used by `HTabs` with the segmented layout).
  final bool asTabs;

  const HSegmented({
    super.key,
    required this.options,
    this.value,
    this.onChanged,
    this.onCleared,
    this.size = HSegmentedSize.md,
    this.hasError = false,
    this.semanticLabel,
    this.asTabs = false,
  });

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final g = _Geo.of(size);
    final index = options.indexWhere((o) => o.value == value);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final x = options.length > 1 && index >= 0 ? (2 * index / (options.length - 1)) - 1 : 0.0;

    return Semantics(
      container: true,
      label: semanticLabel,
      child: Opacity(
        opacity: onChanged == null ? hero.opacityDisabled : 1,
        child: Container(
          height: g.height,
          padding: EdgeInsets.all(g.inset),
          decoration: BoxDecoration(
            color: hero.track,
            borderRadius: BorderRadius.circular(g.radius),
            border: hasError ? Border.all(color: hero.borderDanger) : null,
          ),
          child: Stack(
            children: [
              if (index >= 0)
                AnimatedAlign(
                  duration: reduce ? Duration.zero : HeroMotion.leap,
                  curve: HeroMotion.easeOut,
                  alignment: Alignment(x, 0),
                  child: FractionallySizedBox(
                    widthFactor: 1 / options.length,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: hero.thumb,
                        borderRadius: BorderRadius.circular(g.radius - g.inset),
                        boxShadow: hero.shadowRest,
                      ),
                    ),
                  ),
                ),
              Row(
                children: [
                  for (var i = 0; i < options.length; i++)
                    Expanded(
                      child: _Segment<T>(
                        option: options[i],
                        selected: i == index,
                        geo: g,
                        asTabs: asTabs,
                        index: i,
                        count: options.length,
                        onTap: onChanged == null
                            ? null
                            : () {
                                if (i == index) {
                                  onCleared?.call();
                                } else {
                                  onChanged!(options[i].value);
                                }
                              },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment<T> extends StatelessWidget {
  final HSegmentedOption<T> option;
  final bool selected;
  final _Geo geo;
  final bool asTabs;
  final int index;
  final int count;
  final VoidCallback? onTap;

  const _Segment({required this.option, required this.selected, required this.geo, required this.asTabs, required this.index, required this.count, this.onTap});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final color = !selected
        ? hero.textMuted
        : switch (option.tone) {
            HSegmentedTone.success => hero.successText,
            HSegmentedTone.danger => hero.dangerText,
            null => hero.text,
          };
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: !asTabs,
      label: asTabs ? '${option.label}, tab ${index + 1} of $count' : option.label,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: onTap != null,
        mouseCursor: onTap == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            onTap?.call();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: color),
            duration: HeroMotion.leap,
            curve: HeroMotion.easeOut,
            builder: (context, c, _) => Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (option.dot != null) ...[
                    Container(width: HeroSpacing.s2, height: HeroSpacing.s2, decoration: BoxDecoration(color: option.dot, shape: BoxShape.circle)),
                    const SizedBox(width: HeroSpacing.s2 - 2),
                  ] else if (option.icon != null) ...[
                    Icon(option.icon, size: geo.icon, color: c),
                    const SizedBox(width: HeroSpacing.s1),
                  ],
                  Flexible(
                    child: Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: geo.label.copyWith(color: c, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum HTabsLayout { fill, segmented, start }

/// One tab in [HTabs].
class HTab<T> {
  final T value;
  final String label;
  final IconData? icon;
  final int? count;
  const HTab({required this.value, required this.label, this.icon, this.count});
}

/// Switch between views of one thing (tabs.md). Draws only the bar; the caller swaps the panel.
class HTabs<T> extends StatelessWidget {
  final List<HTab<T>> tabs;
  final T value;
  final ValueChanged<T> onChanged;
  final HTabsLayout layout;
  final HSegmentedSize size;

  const HTabs({super.key, required this.tabs, required this.value, required this.onChanged, this.layout = HTabsLayout.fill, this.size = HSegmentedSize.md});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    if (layout == HTabsLayout.segmented) {
      return HSegmented<T>(
        asTabs: true,
        size: size,
        value: value,
        onChanged: onChanged,
        options: [for (final t in tabs) HSegmentedOption(value: t.value, label: t.count == null ? t.label : '${t.label} ${t.count}', icon: t.icon)],
      );
    }
    final children = [
      for (var i = 0; i < tabs.length; i++)
        _UnderlineTab<T>(tab: tabs[i], selected: tabs[i].value == value, index: i, count: tabs.length, onTap: () => onChanged(tabs[i].value)),
    ];
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: hero.border))),
      child: Row(
        children: layout == HTabsLayout.fill
            ? [for (final c in children) Expanded(child: c)]
            : [for (final c in children) Padding(padding: const EdgeInsets.only(right: HeroSpacing.s6), child: c)],
      ),
    );
  }
}

class _UnderlineTab<T> extends StatelessWidget {
  final HTab<T> tab;
  final bool selected;
  final int index;
  final int count;
  final VoidCallback onTap;

  const _UnderlineTab({required this.tab, required this.selected, required this.index, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final color = selected ? hero.text : hero.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: '${tab.label}, tab ${index + 1} of $count',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: HeroSpacing.targetMin),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (tab.icon != null) ...[Icon(tab.icon, size: HeroIconSize.sm, color: color), const SizedBox(width: HeroSpacing.s1)],
                  Text(tab.label, style: HeroType.textSmStrong.copyWith(color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
                  if (tab.count != null) ...[const SizedBox(width: HeroSpacing.s1), Text('${tab.count}', style: HeroType.textSm.copyWith(color: hero.textMuted))],
                ],
              ),
              const SizedBox(height: HeroSpacing.s2),
              AnimatedContainer(
                duration: HeroMotion.leap,
                height: 2,
                decoration: BoxDecoration(color: selected ? hero.moss600 : null, borderRadius: BorderRadius.circular(HeroRadius.rFull)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
