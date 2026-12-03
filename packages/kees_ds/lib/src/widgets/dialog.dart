import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'button.dart';
import 'sheet.dart';

/// Dialog widths on a tablet or wider (dialog.md, "Sizes"): sm 448 for confirms, md 576 for forms, lg 896 for wide content.
/// On a phone every size is the same inset sheet.
enum HDialogSize { sm, md, lg }

/// A decision that must be made before going on (dialog.md). On a phone it is an inset
/// half-height sheet; on a tablet or wider, the centred panel. The device decides, not the caller.
abstract final class HDialog {
  /// The confirm helper. Returns true when confirmed, false when cancelled or dismissed.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    String? description,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    bool destructive = false,
    bool dismissible = true,
  }) async {
    final result = await Navigator.of(context, rootNavigator: true).push<bool>(
      _DialogRoute<bool>(
        dismissible: dismissible,
        builder: (context) {
          final size = buttonSize(context);
          final phone = isPhone(context);
          return _DialogFrame(
            title: title,
            description: description,
            size: HDialogSize.sm,
            dismissible: dismissible,
            actions: [
              HButton(variant: HButtonVariant.ghost, size: size, expand: phone, onPressed: () => Navigator.of(context).pop(false), child: Text(cancelLabel)),
              HButton(
                variant: destructive ? HButtonVariant.danger : HButtonVariant.primary,
                size: size,
                expand: phone,
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(confirmLabel),
              ),
            ],
          );
        },
      ),
    );
    return result ?? false;
  }

  /// SEN's phone test: shortest side at most `HeroLayout.tablet` (bottom-sheet.md).
  static bool isPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide <= HeroLayout.tablet;

  /// The footer button size: `lg` on the phone sheet, `md` on the centred panel (dialog.md, "Platform notes").
  /// Use it for the buttons a [showHDialog] footer builds.
  static HButtonSize buttonSize(BuildContext context) => isPhone(context) ? HButtonSize.lg : HButtonSize.md;
}

/// The general dialog for forms and content (dialog.md, "API (Flutter)"): header (title, description, close),
/// a [builder] body that scrolls, and a pinned [footer]. Give the footer Cancel (ghost) first and the primary last:
/// the panel right-aligns them in that order; the phone sheet stacks them full width, primary on top.
/// Resolves with the value the dialog is popped with (`Navigator.pop(context, value)`), or null when dismissed.
Future<T?> showHDialog<T>({
  required BuildContext context,
  required String title,
  String? description,
  HDialogSize size = HDialogSize.md,
  WidgetBuilder? builder,
  List<Widget> Function(BuildContext context)? footer,
  bool dismissible = true,
}) => Navigator.of(context, rootNavigator: true).push<T>(
  _DialogRoute<T>(
    dismissible: dismissible,
    builder: (context) => _DialogFrame(
      title: title,
      description: description,
      size: size,
      dismissible: dismissible,
      body: builder?.call(context),
      actions: footer?.call(context) ?? const [],
    ),
  ),
);

class _DialogRoute<T> extends PageRoute<T> {
  final WidgetBuilder builder;
  final bool dismissible;
  _DialogRoute({required this.builder, required this.dismissible});

  @override
  bool get opaque => false;
  @override
  bool get barrierDismissible => dismissible;
  @override
  String? get barrierLabel => 'Close';
  @override
  Color? get barrierColor => null; // painted below so phone and tablet can use different scrims
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => HeroMotion.soar;
  @override
  Duration get reverseTransitionDuration => HeroMotion.dash;

  // Android back and the system back gesture close it only when dismissible (dialog.md); its own buttons still pop.
  @override
  RoutePopDisposition get popDisposition => dismissible ? super.popDisposition : RoutePopDisposition.doNotPop;

  @override
  // A route sits outside any Material, so give its text a style (otherwise Flutter draws its debug underline).
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => DefaultTextStyle(
    style: HeroType.textSm.copyWith(color: HeroTheme.of(context).text),
    child: Builder(builder: builder),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final hero = HeroTheme.of(context);
    final phone = HDialog.isPhone(context);
    final curve = CurvedAnimation(
      parent: animation,
      curve: HeroMotion.easeOut,
      reverseCurve: HeroMotion.easeIn,
    );
    final scrim = phone ? hero.opacityScrim : hero.opacityOverlay;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final panel = reduce
        ? FadeTransition(opacity: curve, child: child)
        : SlideTransition(
            position: Tween(
              begin: Offset(0, phone ? 0.3 : 0.05),
              end: Offset.zero,
            ).animate(curve),
            child: FadeTransition(opacity: curve, child: child),
          );
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: dismissible ? () => Navigator.of(context).pop() : null,
            child: FadeTransition(
              opacity: curve,
              child: ColoredBox(
                color: hero.overlay.withValues(alpha: scrim),
              ),
            ),
          ),
        ),
        panel,
      ],
    );
  }
}

/// The one dialog frame behind [HDialog.confirm] and [showHDialog]: header, an optional scrolling body, footer.
class _DialogFrame extends StatelessWidget {
  final String title;
  final String? description;
  final HDialogSize size;
  final bool dismissible;
  final Widget? body;

  /// Cancel first, the primary last.
  final List<Widget> actions;

  const _DialogFrame({
    required this.title,
    this.description,
    required this.size,
    required this.dismissible,
    this.body,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final phone = HDialog.isPhone(context);
    final mq = MediaQuery.of(context);
    // Content insets: 20 on the sheet, 24 on the panel; the close button sits closer to the edge.
    final side = phone ? HeroSpacing.s5 : HeroSpacing.s6;
    final closeSide = phone ? HeroSpacing.s3 : HeroSpacing.s4;
    final hasBody = body != null;

    final header = Padding(
      padding: EdgeInsets.fromLTRB(side, phone ? HeroSpacing.s2 : HeroSpacing.s4, dismissible ? closeSide : side, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: HeroSpacing.s2),
              child: Semantics(
                header: true,
                namesRoute: true,
                child: Text(title, style: HeroType.titleXl.copyWith(color: hero.text)),
              ),
            ),
          ),
          if (dismissible)
            HIconButton(
              label: 'Close',
              icon: PhosphorIconsRegular.x,
              shape: HIconButtonShape.circle,
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
    final text = description == null
        ? null
        : Padding(
            padding: EdgeInsets.fromLTRB(side, HeroSpacing.s2, side, 0),
            child: Text(description!, style: HeroType.textSm.copyWith(color: hero.textMuted)),
          );
    final scroll = hasBody
        ? Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(side, HeroSpacing.s4, side, HeroSpacing.s4),
              child: body,
            ),
          )
        : null;

    // A divider separates the footer from a body; a confirm without one has none (dialog.md, "Anatomy").
    final buttons = phone
        // The phone sheet: stacked full width, primary (given last) on top, Cancel below it.
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            for (final (i, a) in actions.reversed.indexed) ...[if (i > 0) const SizedBox(height: HeroSpacing.s2), a],
          ])
        : Wrap(alignment: WrapAlignment.end, spacing: HeroSpacing.s2, runSpacing: HeroSpacing.s2, children: actions);
    final Widget? foot = actions.isEmpty
        ? null
        : Container(
            decoration: hasBody ? BoxDecoration(border: Border(top: BorderSide(color: hero.border))) : null,
            padding: EdgeInsets.fromLTRB(side, hasBody ? HeroSpacing.s4 : HeroSpacing.s6, side, phone || hasBody ? HeroSpacing.s4 : HeroSpacing.s6),
            child: buttons,
          );

    final top = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (phone) dismissible ? const HSheetHandle() : const SizedBox(height: HeroSpacing.s2),
        header,
        ?text,
        if (scroll != null) scroll else if (foot == null) const SizedBox(height: HeroSpacing.s6),
      ],
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      // With the sheet's half-height minimum, this pins the footer to the bottom.
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Flexible(child: top), ?foot],
    );
    // The panel's inside never sees the keyboard: the frame rides above it instead.
    final inner = MediaQuery.removeViewInsets(context: context, removeBottom: true, child: content);

    if (phone) {
      // Inset sheet: 8 from the sides and bottom (above the home indicator or the keyboard), every corner r3xl,
      // about half the screen tall, growing for longer content up to the 48 top inset.
      return Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            HeroSpacing.s2,
            HeroSpacing.s12,
            HeroSpacing.s2,
            HeroSpacing.s2 + math.max(mq.padding.bottom, mq.viewInsets.bottom),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: mq.size.height * 0.5 - HeroSpacing.s12,
              minWidth: double.infinity,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: hero.surfaceRaised,
                borderRadius: BorderRadius.circular(HeroRadius.r3xl),
                boxShadow: hero.shadowFly,
              ),
              clipBehavior: Clip.antiAlias,
              child: inner,
            ),
          ),
        ),
      );
    }
    final width = switch (size) {
      HDialogSize.sm => HeroContainer.cMd,
      HDialogSize.md => HeroContainer.cXl,
      HDialogSize.lg => HeroContainer.c4xl,
    };
    // Centred, 24 from the edges and above the keyboard, at most the size's width.
    return Padding(
      padding: EdgeInsets.fromLTRB(HeroSpacing.s6, HeroSpacing.s6, HeroSpacing.s6, HeroSpacing.s6 + mq.viewInsets.bottom),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: Container(
            decoration: BoxDecoration(
              color: hero.surfaceRaised,
              borderRadius: BorderRadius.circular(HeroRadius.rXl),
              boxShadow: hero.shadowFly,
            ),
            clipBehavior: Clip.antiAlias,
            child: inner,
          ),
        ),
      ),
    );
  }
}
