import 'package:flutter/material.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/controllers/task_list_controller.dart';
import '../../app/scope.dart';
import '../../domain/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/task_row.dart';
import 'list_editor.dart';
import 'list_sharing.dart';
import 'task_detail_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key, required this.source});
  final TaskListSource source;

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  late final _controller = TaskListController(AppScope.of(context), widget.source)..addListener(_closeIfListWasDeleted);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _closeIfListWasDeleted() {
    if (_controller.state.listWasDeleted && mounted) closeOwnScreen(context);
  }

  void _openTask(TaskItem task) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => TaskDetailScreen.existing(taskId: task.id)));

  Future<void> _editList(TaskList list) => showListEditor(context, list: list);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final state = _controller.state;
      final hero = HeroTheme.of(context);
      final titleColour = state.colour?.crayon.of(hero).c700 ?? hero.text;
      return Scaffold(
        appBar: AppBar(
          title: Text(state.title, style: HeroType.titleXl.c(titleColour)),
          actions: [
            if (state.canToggleCompleted)
              HIconButton(
                label: state.showsCompleted ? 'Hide completed' : 'Show completed',
                icon: state.showsCompleted ? PhosphorIconsFill.eye : PhosphorIconsRegular.eye,
                onPressed: () => _controller.setShowsCompleted(!state.showsCompleted),
              ),
            if (state.userList case final list?) ...[
              HIconButton(
                label: 'Share list',
                icon: PhosphorIconsRegular.userPlus,
                onPressed: opensRouteOrDialog(() => showListSharing(context, list)),
              ),
              HIconButton(
                label: 'Edit list',
                icon: PhosphorIconsRegular.pencilSimple,
                onPressed: opensRouteOrDialog(() => _editList(list)),
              ),
            ],
            Gap.s2,
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(HeroSpacing.s4, 0, HeroSpacing.s4, HeroSpacing.s6),
                children: [
                  if (state.hasNoTasks)
                    const Padding(
                      padding: EdgeInsets.only(top: HeroSpacing.s6),
                      child: HEmptyState(
                        icon: PhosphorIconsRegular.checkCircle,
                        hue: HCrayon.green,
                        title: 'Nothing here',
                        message: 'Tasks you add show up here.',
                      ),
                    ),
                  for (final section in state.sections)
                    if (section.rows.isNotEmpty) ...[
                      if (section.heading case final heading?)
                        SectionLabel(
                          heading,
                          colour: section.isOverdueHeading
                              ? hero.dangerText
                              : section.headingColour?.crayon.of(hero).c700,
                        )
                      else
                        Gap.s2,
                      HListGroup(
                        children: [
                          for (final row in section.rows)
                            TaskRow(
                              row: row,
                              onCompletedChanged: (isCompleted) =>
                                  _controller.setCompleted(row.task, isCompleted: isCompleted),
                              onOpen: () => _openTask(row.task),
                              onDelete: () => _controller.deleteTask(row.task),
                            ).swipeable(),
                        ],
                      ),
                    ],
                  if (state.hiddenCompletedCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: HeroSpacing.s3),
                      child: HButton(
                        variant: HButtonVariant.ghost,
                        size: HButtonSize.sm,
                        onPressed: () => _controller.setShowsCompleted(true),
                        child: Text('${state.hiddenCompletedCount} completed'),
                      ),
                    ),
                ],
              ),
            ),
            if (state.canAddTasks)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(HeroSpacing.s4, HeroSpacing.s2, HeroSpacing.s4, HeroSpacing.s3),
                  child: QuickAddField(label: 'New task', onAdd: _controller.quickAdd),
                ),
              ),
          ],
        ),
      );
    },
  );
}
