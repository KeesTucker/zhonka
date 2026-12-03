import 'package:flutter/material.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/controllers/list_editor_controller.dart';
import '../../app/scope.dart';
import '../../domain/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Opens the new-list dialog, or the edit dialog for [list].
Future<void> showListEditor(BuildContext context, {TaskList? list}) async {
  final controller = ListEditorController(AppScope.of(context), list: list);
  Future<void> save(BuildContext dialogContext) async {
    final errorMessage = await controller.save();
    if (!dialogContext.mounted) return;
    errorMessage == null ? Navigator.pop(dialogContext) : showToast(dialogContext, errorMessage);
  }

  Future<void> delete(BuildContext dialogContext) async {
    final isConfirmed = await confirmDelete(
      dialogContext,
      'Delete ${list!.name}?',
      description: 'This deletes the list and every task in it, here and on the server.',
    );
    if (!isConfirmed) return;
    await controller.delete();
    if (dialogContext.mounted) Navigator.pop(dialogContext);
  }

  await showHDialog<void>(
    context: context,
    title: list == null ? 'New list' : 'Edit list',
    size: HDialogSize.sm,
    builder: (dialogContext) => ListenableBuilder(
      listenable: controller,
      builder: (dialogContext, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          HTextField(
            label: 'Name',
            value: controller.state.name,
            autofocus: list == null,
            onChanged: controller.setName,
            onSubmitted: (_) => save(dialogContext),
          ),
          Gap.s4,
          const HFieldLabel(label: 'Colour'),
          Gap.s2,
          _ColourPicker(selected: controller.state.colour, onSelected: controller.setColour),
        ],
      ),
    ),
    footer: (dialogContext) => dialogFooter(
      dialogContext,
      onSave: () => save(dialogContext),
      extra: list == null
          ? null
          : HIconButton(
              label: 'Delete list',
              icon: PhosphorIconsRegular.trash,
              variant: HButtonVariant.danger,
              onPressed: opensRouteOrDialog(() => delete(dialogContext)),
            ),
    ),
  );
  controller.dispose();
}

class _ColourPicker extends StatelessWidget {
  const _ColourPicker({required this.selected, required this.onSelected});
  final ListColour selected;
  final ValueChanged<ListColour> onSelected;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return Wrap(
      spacing: HeroSpacing.s2,
      runSpacing: HeroSpacing.s2,
      children: [
        for (final colour in ListColour.values)
          Semantics(
            button: true,
            selected: colour == selected,
            label: colour.name,
            child: GestureDetector(
              onTap: () => onSelected(colour),
              child: Container(
                width: HeroSpacing.s10,
                height: HeroSpacing.s10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colour.crayon.of(hero).c500,
                  border: Border.all(color: colour == selected ? hero.text : Colors.transparent, width: 2),
                ),
                child: colour == selected
                    ? Icon(PhosphorIconsBold.check, size: HeroIconSize.md, color: onCrayonFill)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}
