import 'package:flutter/material.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/controllers/task_detail_controller.dart';
import '../../app/scope.dart';
import '../../domain/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/task_row.dart';

class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen.existing({super.key, required String this.taskId}) : newTaskListId = null;
  const TaskDetailScreen.creating({super.key, required String listId}) : taskId = null, newTaskListId = listId;

  final String? taskId;
  final String? newTaskListId;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late final TaskDetailController _controller = _createController()..addListener(_closeIfTaskWasDeleted);

  TaskDetailController _createController() {
    final services = AppScope.of(context);
    final taskId = widget.taskId;
    return taskId == null
        ? TaskDetailController.creating(services, listId: widget.newTaskListId!)
        : TaskDetailController.existing(services, taskId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _closeIfTaskWasDeleted() {
    if (_controller.state.taskWasDeleted && mounted) closeOwnScreen(context);
  }

  Future<void> _save() async {
    final errorMessage = await _controller.save();
    if (!mounted) return;
    errorMessage == null ? Navigator.pop(context) : showToast(context, errorMessage);
  }

  Future<void> _delete() async {
    final isConfirmed = await confirmDelete(context, 'Delete ${_controller.state.draft.title}?');
    if (!isConfirmed) return;
    await _controller.delete();
  }

  Future<void> _pickDay() async {
    final state = _controller.state;
    final picked = await showDatePicker(
      context: context,
      initialDate: state.draft.due?.day ?? state.today,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) _controller.setDueDay(picked);
  }

  Future<void> _pickTime() async {
    final start = _controller.timePickerStart;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: start.hour, minute: start.minute),
    );
    if (picked != null) _controller.setDueTime(hour: picked.hour, minute: picked.minute);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final state = _controller.state;
      final draft = state.draft;
      return Scaffold(
        appBar: AppBar(
          title: Text(state.isNew ? 'New task' : 'Details'),
          actions: [
            if (!state.isNew)
              HIconButton(label: 'Delete', icon: PhosphorIconsRegular.trash, onPressed: opensRouteOrDialog(_delete)),
            Gap.s2,
            HButton(size: HButtonSize.sm, onPressed: _save, child: const Text('Done')),
            Gap.s4,
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(HeroSpacing.s4),
          children: [
            HTextField(
              label: 'Title',
              value: draft.title,
              autofocus: state.isNew,
              textInputAction: TextInputAction.next,
              onChanged: _controller.setTitle,
            ),
            Gap.s4,
            HTextarea(label: 'Notes', optional: true, value: draft.notes, minLines: 2, onChanged: _controller.setNotes),
            const SectionLabel('When'),
            HSwitch.row(
              label: 'Date',
              icon: PhosphorIconsRegular.calendarBlank,
              value: state.hasDueDate,
              onChanged: _controller.setHasDueDate,
            ),
            if (state.hasDueDate) ...[
              Gap.s2,
              HListGroup(
                children: [
                  HListRow(
                    title: state.dueDayText!,
                    icon: PhosphorIconsRegular.calendarDot,
                    onTap: opensRouteOrDialog(_pickDay),
                  ),
                ],
              ),
              Gap.s2,
              HSwitch.row(
                label: 'Time',
                icon: PhosphorIconsRegular.clock,
                value: state.hasDueTime,
                onChanged: _controller.setHasDueTime,
              ),
              if (state.hasDueTime) ...[
                Gap.s2,
                HListGroup(
                  children: [
                    HListRow(
                      title: state.dueTimeText!,
                      icon: PhosphorIconsRegular.clock,
                      onTap: opensRouteOrDialog(_pickTime),
                    ),
                  ],
                ),
              ],
            ],
            const SectionLabel('Organise'),
            HSwitch.row(
              label: 'Flag',
              icon: PhosphorIconsRegular.flag,
              value: draft.isFlagged,
              onChanged: _controller.setFlagged,
            ),
            Gap.s4,
            HFieldLabel(label: 'Priority'),
            Gap.s2,
            HSegmented<TaskPriority>(
              semanticLabel: 'Priority',
              value: draft.priority,
              onChanged: _controller.setPriority,
              options: const [
                HSegmentedOption(value: TaskPriority.none, label: 'None'),
                HSegmentedOption(value: TaskPriority.low, label: 'Low'),
                HSegmentedOption(value: TaskPriority.medium, label: 'Medium'),
                HSegmentedOption(value: TaskPriority.high, label: 'High'),
              ],
            ),
            Gap.s4,
            HSelect<String>(
              label: 'List',
              value: draft.listId,
              onChanged: _controller.setList,
              options: [for (final list in state.availableLists) HOption(value: list.id, label: list.name)],
            ),
            if (state.canHaveSubtasks) ...[
              const SectionLabel('Subtasks'),
              if (state.subtasks.isNotEmpty) ...[
                HListGroup(
                  children: [
                    for (final row in state.subtasks)
                      TaskRow(
                        row: row,
                        onCompletedChanged: (isCompleted) =>
                            _controller.setSubtaskCompleted(row.task, isCompleted: isCompleted),
                        onOpen: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => TaskDetailScreen.existing(taskId: row.task.id)),
                        ),
                        onDelete: () => _controller.deleteSubtask(row.task),
                      ).swipeable(),
                  ],
                ),
                Gap.s2,
              ],
              QuickAddField(label: 'Add subtask', onAdd: _controller.addSubtask),
            ],
          ],
        ),
      );
    },
  );
}
