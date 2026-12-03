import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Swipe left to reveal a delete button behind the row; nothing is deleted until that button is tapped. Tapping
/// the open row or swiping it back closes it.
class SwipeToDelete extends StatefulWidget {
  SwipeToDelete({required Object id, required this.onDelete, required this.child}) : super(key: ValueKey(id));
  final VoidCallback onDelete;
  final Widget child;

  @override
  State<SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<SwipeToDelete> with SingleTickerProviderStateMixin {
  static const _buttonWidth = HeroSpacing.s20;
  static const _flingVelocity = 300;
  late final _openAmount = AnimationController(vsync: this, duration: HeroMotion.leap);

  @override
  void dispose() {
    _openAmount.dispose();
    super.dispose();
  }

  void _settle(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final isFling = velocity.abs() > _flingVelocity;
    final shouldOpen = isFling ? velocity < 0 : _openAmount.value > 0.5;
    _openAmount.animateTo(shouldOpen ? 1 : 0, curve: HeroMotion.easeStandard);
  }

  void _close() => _openAmount.animateTo(0, curve: HeroMotion.easeStandard);

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onHorizontalDragUpdate: (details) => _openAmount.value -= details.primaryDelta! / _buttonWidth,
    onHorizontalDragEnd: _settle,
    child: AnimatedBuilder(
      animation: _openAmount,
      builder: (context, child) {
        final hero = HeroTheme.of(context);
        final isOpen = _openAmount.value > 0;
        // The tree keeps one shape while the row moves, so the drag survives the row opening.
        return Stack(
          children: [
            Positioned.fill(
              child: isOpen
                  ? ColoredBox(
                      color: hero.dangerBg,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          width: _buttonWidth,
                          child: Center(
                            child: HIconButton(
                              label: 'Delete',
                              icon: PhosphorIconsRegular.trash,
                              variant: HButtonVariant.danger,
                              onPressed: widget.onDelete,
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Transform.translate(
              offset: Offset(-_openAmount.value * _buttonWidth, 0),
              child: ColoredBox(
                color: isOpen ? hero.surface : Colors.transparent,
                // While open, a tap on the row closes it instead of reaching the row.
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: isOpen ? _close : null,
                  child: AbsorbPointer(absorbing: isOpen, child: child),
                ),
              ),
            ),
          ],
        );
      },
      child: widget.child,
    ),
  );
}

/// List header with the space a new section needs above it.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.colour, this.actions = const []});
  final String text;
  final Color? colour;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: HeroSpacing.s6, bottom: HeroSpacing.s1),
    child: HListHeader(label: text, color: colour, actions: actions),
  );
}

/// For a button that opens a route or dialog: runs [action] without handing its Future to `HButton`, whose
/// loading state would otherwise spin behind the dialog until it closes.
VoidCallback opensRouteOrDialog(FutureOr<void> Function() action) =>
    () => unawaited(Future.sync(action));

void showToast(BuildContext context, String text) =>
    HToast.show(context, message: text, duration: const Duration(seconds: 2));

/// Cancel (ghost) then the primary, sized and stretched the way `HDialog.confirm` does it.
List<Widget> dialogFooter(
  BuildContext dialogContext, {
  required VoidCallback onSave,
  String saveLabel = 'Save',
  Widget? extra,
}) {
  final size = HDialog.buttonSize(dialogContext);
  final isPhone = HDialog.isPhone(dialogContext);
  return [
    ?extra,
    HButton(
      variant: HButtonVariant.ghost,
      size: size,
      expand: isPhone,
      onPressed: () => Navigator.pop(dialogContext),
      child: const Text('Cancel'),
    ),
    HButton(size: size, expand: isPhone, onPressed: onSave, child: Text(saveLabel)),
  ];
}

/// The "New task" row: submit adds and empties it, ready for the next one, as in Reminders.
class QuickAddField extends StatefulWidget {
  const QuickAddField({super.key, required this.label, required this.onAdd});
  final String label;
  final Future<void> Function(String text) onAdd;

  @override
  State<QuickAddField> createState() => _QuickAddFieldState();
}

class _QuickAddFieldState extends State<QuickAddField> {
  String _text = '';

  /// Counts adds. Each add builds a fresh field, which clears it whatever the frame timing.
  int _addCount = 0;

  Future<void> _add() async {
    final text = _text;
    setState(() {
      _text = '';
      _addCount++;
    });
    await widget.onAdd(text);
  }

  @override
  Widget build(BuildContext context) => HTextField(
    key: ValueKey(_addCount),
    label: widget.label,
    hideLabel: true,
    placeholder: widget.label,
    iconStart: PhosphorIconsRegular.plusCircle,
    // After an add the fresh field takes focus back, so the keyboard stays up for the next task.
    autofocus: _addCount > 0,
    textInputAction: TextInputAction.done,
    onChanged: (text) => _text = text,
    onSubmitted: (_) => _add(),
  );
}

/// Closes the screen [context] belongs to, even when a dialog sits on top of it.
void closeOwnScreen(BuildContext context) {
  final route = ModalRoute.of(context);
  if (route == null || !route.isActive) return;
  Navigator.of(context).removeRoute(route);
}

Future<bool> confirmDelete(BuildContext context, String title, {String? description}) =>
    HDialog.confirm(context, title: title, description: description, confirmLabel: 'Delete', destructive: true);
