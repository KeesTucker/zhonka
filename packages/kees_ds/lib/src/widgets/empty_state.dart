import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'card.dart';
import 'crayon.dart';

enum HEmptyStateKind { empty, noResults, error }

/// What a list or tab shows with nothing in it, and the way to fill it or get back (empty-state.md).
/// The action is always a button, unless the user truly cannot act.
class HEmptyState extends StatelessWidget {
  final HEmptyStateKind kind;
  final IconData icon;
  final HCrayon hue;
  final String title;
  final String message;
  final Widget? action;
  final bool framed;

  /// Centred (empty-state.md) or left-aligned (the onboarding card on the Polish boards).
  final bool centred;

  const HEmptyState({
    super.key,
    this.kind = HEmptyStateKind.empty,
    required this.icon,
    this.hue = HCrayon.teal,
    required this.title,
    required this.message,
    this.action,
    this.framed = true,
    this.centred = true,
  });

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final align = centred ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final textAlign = centred ? TextAlign.center : TextAlign.start;
    final column = Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        HIconTile(icon: icon, hue: hue, size: HeroSpacing.s10, iconSize: HeroIconSize.md),
        const SizedBox(height: HeroSpacing.s3),
        Semantics(
          liveRegion: kind == HEmptyStateKind.noResults,
          child: Text(title, textAlign: textAlign, style: HeroType.titleBase.copyWith(color: hero.text)),
        ),
        const SizedBox(height: HeroSpacing.s1),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: HeroContainer.cSm),
          child: Text(message, textAlign: textAlign, style: HeroType.textSm.copyWith(color: hero.textMuted)),
        ),
        if (action != null) ...[const SizedBox(height: HeroSpacing.s4), action!],
      ],
    );
    final padded = Padding(padding: const EdgeInsets.all(HeroSpacing.s6), child: column);
    return framed ? HCard(padding: EdgeInsets.zero, child: SizedBox(width: double.infinity, child: padded)) : padded;
  }
}
