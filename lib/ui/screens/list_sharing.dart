import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/controllers/list_sharing_controller.dart';
import '../../app/scope.dart';
import '../../domain/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Opens the dialog that shares [list] with other people on the server.
Future<void> showListSharing(BuildContext context, TaskList list) async {
  final controller = ListSharingController(AppScope.of(context), listId: list.id);
  unawaited(controller.load());
  await showHDialog<void>(
    context: context,
    title: 'Share ${list.name}',
    size: HDialogSize.sm,
    builder: (_) => ListenableBuilder(listenable: controller, builder: (_, _) => _ListSharingBody(controller)),
  );
  controller.dispose();
}

class _ListSharingBody extends StatelessWidget {
  const _ListSharingBody(this._controller);
  final ListSharingController _controller;

  Future<void> _stopSharingWith(BuildContext context, SharedPersonRow person) async {
    final isConfirmed = await HDialog.confirm(
      context,
      title: 'Stop sharing with ${person.name}?',
      description: 'The list goes from their account. It stays in yours.',
      confirmLabel: 'Stop sharing',
      destructive: true,
    );
    if (!isConfirmed) return;
    final errorMessage = await _controller.stopSharingWith(person);
    if (errorMessage != null && context.mounted) showToast(context, errorMessage);
  }

  @override
  Widget build(BuildContext context) {
    final state = _controller.state;
    if (state.isLoading) return const Center(child: HSpinner());
    if (state.loadErrorMessage case final message?) {
      return Text(message, style: HeroType.textBase.c(HeroTheme.of(context).textMuted));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        HTextField(
          label: 'Username',
          helper: 'Their username on your server. They can add, edit and tick off tasks.',
          error: state.shareErrorMessage,
          value: state.username,
          onChanged: _controller.setUsername,
          onSubmitted: (_) => _controller.share(),
        ),
        Gap.s4,
        HButton(expand: true, onPressed: _controller.share, child: const Text('Share')),
        if (state.people.isNotEmpty) ...[
          const SectionLabel('Shared with'),
          HListGroup(
            children: [
              for (final person in state.people)
                HListRow(
                  title: person.name,
                  subtitle: person.accessText,
                  icon: PhosphorIconsRegular.userCircle,
                  trailing: HIconButton(
                    label: 'Stop sharing with ${person.name}',
                    icon: PhosphorIconsRegular.userMinus,
                    onPressed: opensRouteOrDialog(() => _stopSharingWith(context, person)),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
