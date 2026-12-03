import '../../domain/models.dart';
import '../../domain/task_views.dart';
import '../formatting.dart';

/// TaskRowState is everything a task row draws, worked out here so the row widget only lays it out.
final class TaskRowState {
  const TaskRowState({
    required this.task,
    required this.colour,
    required this.dueText,
    required this.isOverdue,
    required this.listName,
    required this.isSubtask,
  });

  final TaskItem task;
  final ListColour colour;
  final String? dueText;
  final bool isOverdue;

  /// Shown on views that mix lists; null inside a list.
  final String? listName;
  final bool isSubtask;
}

TaskRowState buildTaskRow(
  TaskItem task, {
  required Map<String, TaskList> listsById,
  required DateTime now,
  required DateTime today,
  required bool showsListName,
  bool isSubtask = false,
}) {
  final list = listsById[task.listId];
  final due = task.due;
  return TaskRowState(
    task: task,
    colour: list?.colour ?? ListColour.blue,
    dueText: due == null ? null : describeDue(due, today: today),
    isOverdue: isOverdue(task, now: now),
    listName: showsListName ? list?.name : null,
    isSubtask: isSubtask,
  );
}
