import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';

/// Panel padding (panel.md): [md] 24 (default), [lg] 32 for reading pages, [none] when the content handles its own.
enum HPanelPadding { none, md, lg }

/// The white container a page is built in, a rounded surface on the app's grey background (panel.md).
/// `surfaceRaised`, `rXl`, a hairline `border` ring, no shadow. Panels sit 8 apart and 8 from the window edge.
class HPanel extends StatelessWidget {
  final Widget child;
  final HPanelPadding padding;

  /// True (default): fills the space its layout gives it and scrolls its own content. False: grows with its content.
  final bool scroll;

  const HPanel({super.key, required this.child, this.padding = HPanelPadding.md, this.scroll = true});

  static double _inset(HPanelPadding p) => switch (p) {
    HPanelPadding.none => 0,
    HPanelPadding.md => HeroSpacing.s6,
    HPanelPadding.lg => HeroSpacing.s8,
  };

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final inset = EdgeInsets.all(_inset(padding));
    final radius = BorderRadius.circular(HeroRadius.rXl);
    final fill = BoxDecoration(color: hero.surfaceRaised, borderRadius: radius);
    // The ring paints in front, so content at the edge (padding none) never covers it.
    final ring = BoxDecoration(borderRadius: radius, border: Border.all(color: hero.border));
    if (!scroll) {
      return Container(width: double.infinity, decoration: fill, foregroundDecoration: ring, padding: inset, clipBehavior: Clip.antiAlias, child: child);
    }
    return LayoutBuilder(
      builder: (context, c) => Container(
        // Fill whichever axes are bounded, so the panel is the page and its content scrolls inside it.
        constraints: BoxConstraints(minWidth: c.hasBoundedWidth ? c.maxWidth : 0, minHeight: c.hasBoundedHeight ? c.maxHeight : 0),
        decoration: fill,
        foregroundDecoration: ring,
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: inset,
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}
