import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'dialog.dart';
import 'field_frame.dart';
import 'list_row.dart';
import 'sheet.dart';

/// One choice from a list of six or more (select.md), in the TextField frame. Tapping the box opens the
/// options as choice rows: a bottom sheet on a phone, a centred panel on a tablet or wider (proposed Flutter
/// presentation; select.md has none yet). [onChanged] null disables it.
class HSelect<T> extends StatefulWidget {
  final String label;

  /// Hides the label visually; it stays as semantics and is the sheet's title.
  final bool hideLabel;
  final bool optional;
  final String? helper;

  /// Wins over the validator's message.
  final String? error;

  /// An instruction ("Choose a year level") in `textSubtle` until a value is picked. Never an option itself.
  final String? placeholder;
  final List<HOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final HFieldSize size;
  final FormFieldValidator<T>? validator;
  final AutovalidateMode autovalidateMode;

  const HSelect({
    super.key,
    required this.label,
    this.hideLabel = false,
    this.optional = false,
    this.helper,
    this.error,
    this.placeholder,
    required this.options,
    this.value,
    this.onChanged,
    this.size = HFieldSize.lg,
    this.validator,
    this.autovalidateMode = AutovalidateMode.onUserInteraction,
  });

  @override
  State<HSelect<T>> createState() => _HSelectState<T>();
}

class _HSelectState<T> extends State<HSelect<T>> {
  bool _hovered = false;
  bool _focused = false;
  bool _open = false;

  bool get _enabled => widget.onChanged != null;

  HOption<T>? get _chosen {
    for (final o in widget.options) {
      if (o.value == widget.value) return o;
    }
    return null;
  }

  Future<void> _show(FormFieldState<T> field) async {
    setState(() => _open = true);
    final picked = await Navigator.of(context, rootNavigator: true).push<HOption<T>>(
      _SelectRoute<T>(label: widget.label, options: widget.options, value: widget.value),
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (picked == null) return;
    field.didChange(picked.value);
    widget.onChanged?.call(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final w = widget;
    return FormField<T>(
      initialValue: w.value,
      enabled: _enabled,
      autovalidateMode: w.autovalidateMode,
      // Reads the caller's value, which the select reports and never holds itself.
      validator: w.validator == null ? null : (_) => w.validator!(widget.value),
      builder: (field) {
        final error = (w.error != null && w.error!.isNotEmpty) ? w.error : field.errorText;
        final hasError = error != null && error.isNotEmpty;
        final chosen = _chosen;
        final height = HFieldMetrics.height(w.size);
        final box = HFieldBox(
          // Shown while its sheet is open as well as on keyboard focus.
          focused: _focused || _open,
          hovered: _hovered,
          hasError: hasError,
          enabled: _enabled,
          padding: EdgeInsets.symmetric(horizontal: HFieldMetrics.paddingX(w.size)),
          child: ConstrainedBox(
            // Inner height is the box height less its 1px border top and bottom.
            constraints: BoxConstraints(minHeight: height - 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    chosen?.label ?? w.placeholder ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: HeroType.textBase.copyWith(color: chosen == null || !_enabled ? hero.textSubtle : hero.text),
                  ),
                ),
                const SizedBox(width: HeroSpacing.s2),
                Icon(PhosphorIconsRegular.caretDown, size: HFieldMetrics.icon(w.size), color: _enabled ? hero.textMuted : hero.textSubtle),
              ],
            ),
          ),
        );
        final pad = (HeroSpacing.targetMin - height) / 2;
        final open = _enabled ? () => _show(field) : null;
        return HFieldFrame(
          label: w.label,
          hideLabel: w.hideLabel,
          optional: w.optional,
          helper: w.helper,
          error: error,
          child: Semantics(
            button: true,
            enabled: _enabled,
            focusable: _enabled,
            value: chosen?.label ?? w.placeholder,
            validationResult: hasError ? SemanticsValidationResult.invalid : SemanticsValidationResult.none,
            excludeSemantics: true,
            onTap: open,
            // The whole box opens the select; no press shrink on a form field (select.md).
            child: FocusableActionDetector(
              enabled: _enabled,
              mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
              onShowFocusHighlight: (v) => setState(() => _focused = v),
              onShowHoverHighlight: (v) => setState(() => _hovered = v),
              actions: <Type, Action<Intent>>{
                ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
                  open?.call();
                  return null;
                }),
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: open,
                // md (40) is padded to the 44 target (text-field.md, "Hit area").
                child: Padding(padding: EdgeInsets.symmetric(vertical: pad > 0 ? pad : 0), child: box),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The options sheet. Kept private to the select (bottom-sheet.md: HSheetRoute stays private until a third user).
class _SelectRoute<T> extends PopupRoute<HOption<T>> {
  final String label;
  final List<HOption<T>> options;
  final T? value;
  _SelectRoute({required this.label, required this.options, required this.value});

  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => 'Close';
  @override
  Color? get barrierColor => null; // painted below so phone and tablet can use different scrims, as HDialog
  @override
  Duration get transitionDuration => HeroMotion.soar;
  @override
  Duration get reverseTransitionDuration => HeroMotion.leap;

  @override
  // A route sits outside any Material, so give its text a style (otherwise Flutter draws its debug underline).
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final hero = HeroTheme.of(context);
    return DefaultTextStyle(
      style: HeroType.textSm.copyWith(color: hero.text),
      child: _SelectSheet<T>(label: label, options: options, value: value),
    );
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    final hero = HeroTheme.of(context);
    final phone = HDialog.isPhone(context);
    final curve = CurvedAnimation(parent: animation, curve: HeroMotion.easeOut, reverseCurve: HeroMotion.easeIn);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Reduced motion: fade only, no rise (bottom-sheet.md).
    final panel = reduce
        ? FadeTransition(opacity: curve, child: child)
        : (phone
              ? SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curve), child: child)
              : SlideTransition(
                  position: Tween(begin: const Offset(0, 0.05), end: Offset.zero).animate(curve),
                  child: FadeTransition(opacity: curve, child: child),
                ));
    return Stack(
      children: [
        Positioned.fill(
          child: Semantics(
            label: 'Close',
            button: true,
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: FadeTransition(
                opacity: curve,
                // Scrim: 20% on the phone sheet, 60% behind the centred panel (bottom-sheet.md, dialog.md).
                child: ColoredBox(color: hero.overlay.withValues(alpha: phone ? hero.opacityScrim : hero.opacityOverlay)),
              ),
            ),
          ),
        ),
        panel,
      ],
    );
  }
}

class _SelectSheet<T> extends StatefulWidget {
  final String label;
  final List<HOption<T>> options;
  final T? value;
  const _SelectSheet({required this.label, required this.options, required this.value});

  @override
  State<_SelectSheet<T>> createState() => _SelectSheetState<T>();
}

class _SelectSheetState<T> extends State<_SelectSheet<T>> {
  double _drag = 0;
  bool _dragging = false;

  // Drag down past a quarter of the sheet, or flick, to close (bottom-sheet.md, "Behaviour").
  static const double _flick = 700;

  void _onDragEnd(DragEndDetails d, double height) {
    if (d.primaryVelocity != null && d.primaryVelocity! > _flick || _drag > height / 4) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _dragging = false;
      _drag = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final phone = HDialog.isPhone(context);
    final mq = MediaQuery.of(context);
    void close() => Navigator.of(context).pop();
    // Close leads on the phone sheet (the iOS layout); on the centred panel it trails, as Dialog.
    final header = HSheetHeader(title: widget.label, onClose: close, showHandle: phone, closeOnRight: !phone);
    final rows = <Widget>[
      for (var i = 0; i < widget.options.length; i++) ...[
        if (i > 0) const SizedBox(height: HeroSpacing.s2),
        HListRow.choice(
          title: widget.options[i].label,
          subtitle: widget.options[i].description,
          icon: widget.options[i].icon,
          enabled: widget.options[i].enabled,
          selected: widget.options[i].value == widget.value,
          onTap: () => Navigator.of(context).pop(widget.options[i]),
        ),
      ],
    ];
    Widget body(EdgeInsets padding) => Flexible(
      child: SingleChildScrollView(
        padding: padding,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: rows),
      ),
    );

    if (phone) {
      // Sized to its options, up to the 64 top inset of a full-height sheet (bottom-sheet.md).
      final maxHeight = mq.size.height - HeroSpacing.s16;
      return Align(
        alignment: Alignment.bottomCenter,
        child: AnimatedContainer(
            duration: _dragging ? Duration.zero : HeroMotion.leap,
            curve: HeroMotion.easeOut,
            transform: Matrix4.translationValues(0, _drag, 0),
            constraints: BoxConstraints(maxHeight: maxHeight),
            decoration: BoxDecoration(
              // The canvas, as the SidePeek sheet: choice rows are card surfaces with a white rim, which vanish on white.
              color: hero.canvasSheet,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(HeroRadius.r3xl)),
              boxShadow: hero.shadowFly,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The handle and header drag the sheet; the close button is the alternative.
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (_) => setState(() => _dragging = true),
                  onVerticalDragUpdate: (d) => setState(() => _drag = (_drag + d.delta.dy).clamp(0, maxHeight)),
                  onVerticalDragEnd: (d) => _onDragEnd(d, maxHeight),
                  child: header,
                ),
                body(EdgeInsets.fromLTRB(HeroSpacing.s4, HeroSpacing.s2, HeroSpacing.s4, HeroSpacing.s4 + mq.padding.bottom)),
              ],
            ),
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(HeroSpacing.s6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: HeroContainer.cMd),
          child: Container(
            decoration: BoxDecoration(
              color: hero.canvasSheet,
              borderRadius: BorderRadius.circular(HeroRadius.rXl),
              boxShadow: hero.shadowFly,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                body(const EdgeInsets.fromLTRB(HeroSpacing.s4, HeroSpacing.s2, HeroSpacing.s4, HeroSpacing.s4)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
