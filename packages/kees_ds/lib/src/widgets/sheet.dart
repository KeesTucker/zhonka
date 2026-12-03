import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'button.dart';

/// The drag handle every sheet carries (bottom-sheet.md): 40 x 4, `borderStrong`, 8 from the top. Decorative.
class HSheetHandle extends StatelessWidget {
  const HSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: HeroSpacing.s2),
        child: Center(
          child: Container(
            width: HeroSpacing.s10,
            height: HeroSpacing.s1,
            decoration: BoxDecoration(color: hero.borderStrong, borderRadius: BorderRadius.circular(HeroRadius.rFull)),
          ),
        ),
      ),
    );
  }
}

/// The SidePeek header (bottom-sheet.md, side-peek.md): title centred, close on the left in a sheet
/// and on the right in a side peek, an optional action on the opposite side to the close.
class HSheetHeader extends StatelessWidget {
  final String? title;
  final VoidCallback? onClose;
  final Widget? action;

  /// True in a side peek: close moves to the trailing edge and the action to the leading edge.
  final bool closeOnRight;

  /// Sheets show the handle above the header; side peeks do not.
  final bool showHandle;

  const HSheetHeader({super.key, this.title, this.onClose, this.action, this.closeOnRight = false, this.showHandle = true});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final close = onClose == null
        ? null
        : HIconButton(
            label: 'Close',
            icon: PhosphorIconsRegular.x,
            variant: HButtonVariant.outline,
            shape: HIconButtonShape.circle,
            onPressed: onClose,
          );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (showHandle) const HSheetHandle(),
      Padding(
        padding: const EdgeInsets.fromLTRB(HeroSpacing.s3, HeroSpacing.s2, HeroSpacing.s3, HeroSpacing.s2),
        child: SizedBox(
          height: HeroSpacing.targetMin,
          width: double.infinity,
          child: Stack(alignment: Alignment.center, children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s12 + HeroSpacing.s6),
                child: Semantics(
                  header: true,
                  namesRoute: true,
                  child: Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: HeroType.titleBase.copyWith(color: hero.text)),
                ),
              ),
            if (close != null) Positioned(left: closeOnRight ? null : 0, right: closeOnRight ? 0 : null, child: close),
            if (action != null) Positioned(left: closeOnRight ? 0 : null, right: closeOnRight ? null : 0, child: action!),
          ]),
        ),
      ),
    ]);
  }
}
