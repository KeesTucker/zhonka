import 'dates.dart';
import 'models.dart';

/// Rules for which tasks each view shows and in what order, as Reminders does it.

bool isDueOnOrBefore(TaskItem task, DateTime day) {
  final due = task.due;
  return due != null && dayNumber(due.day) <= dayNumber(day);
}

bool isOverdue(TaskItem task, {required DateTime now}) {
  final due = task.due;
  if (due == null || task.isCompleted) return false;
  return due.hasTime ? due.moment.isBefore(now) : dayNumber(due.day) < dayNumber(now);
}

/// Today includes anything overdue, so nothing slips off the list unseen.
bool belongsInSmartList(TaskItem task, SmartList smartList, {required DateTime today}) => switch (smartList) {
  SmartList.today => !task.isCompleted && isDueOnOrBefore(task, today),
  SmartList.scheduled => !task.isCompleted && task.due != null,
  SmartList.all => !task.isCompleted,
  SmartList.flagged => !task.isCompleted && task.isFlagged,
  SmartList.completed => task.isCompleted,
};

/// Tasks waiting to be deleted on the server are already gone as far as the user is concerned.
bool isVisible(TaskItem task) => task.pendingChange != PendingChange.delete;

/// Open tasks by due date (undated last), then priority, then oldest first. Completed tasks follow, newest first.
int compareTasksForDisplay(TaskItem first, TaskItem second) {
  if (first.isCompleted != second.isCompleted) return first.isCompleted ? 1 : -1;
  if (first.isCompleted) return second.completedAt!.compareTo(first.completedAt!);
  final firstDue = first.due?.moment;
  final secondDue = second.due?.moment;
  if (firstDue != secondDue) {
    if (firstDue == null) return 1;
    if (secondDue == null) return -1;
    final byDue = firstDue.compareTo(secondDue);
    if (byDue != 0) return byDue;
  }
  final byPriority = _priorityRank(second.priority).compareTo(_priorityRank(first.priority));
  if (byPriority != 0) return byPriority;
  return first.createdAt.compareTo(second.createdAt);
}

int _priorityRank(TaskPriority priority) => switch (priority) {
  TaskPriority.none => 0,
  TaskPriority.low => 1,
  TaskPriority.medium => 2,
  TaskPriority.high => 3,
};

List<TaskItem> sortedForDisplay(Iterable<TaskItem> tasks) => [...tasks]..sort(compareTasksForDisplay);

/// TaskWithSubtasks is a top-level task and the subtasks under it, as a list screen shows them.
final class TaskWithSubtasks {
  const TaskWithSubtasks(this.task, this.subtasks);
  final TaskItem task;
  final List<TaskItem> subtasks;
}

/// Nests subtasks under their parent. A subtask whose parent isn't in [tasks] shows at the top level.
List<TaskWithSubtasks> nestSubtasks(Iterable<TaskItem> tasks) {
  final sortedTasks = sortedForDisplay(tasks);
  final presentIds = {for (final task in sortedTasks) task.id};
  final subtasksByParentId = <String, List<TaskItem>>{};
  final topLevelTasks = <TaskItem>[];
  for (final task in sortedTasks) {
    final parentId = task.parentId;
    final hasParentHere = parentId != null && parentId != task.id && presentIds.contains(parentId);
    if (hasParentHere) {
      subtasksByParentId.putIfAbsent(parentId, () => []).add(task);
    } else {
      topLevelTasks.add(task);
    }
  }
  return [for (final task in topLevelTasks) TaskWithSubtasks(task, subtasksByParentId[task.id] ?? const [])];
}

/// ScheduledDay is one heading on the Scheduled view. [day] is null for the overdue group.
final class ScheduledDay {
  const ScheduledDay(this.day, this.tasks);
  final DateTime? day;
  final List<TaskItem> tasks;

  bool get isOverdueGroup => day == null;
}

/// Overdue first, then one group per due day.
List<ScheduledDay> groupByDueDay(Iterable<TaskItem> tasks, {required DateTime today}) {
  final overdue = <TaskItem>[];
  final byDay = <int, List<TaskItem>>{};
  final days = <int, DateTime>{};
  for (final task in sortedForDisplay(tasks)) {
    final due = task.due;
    if (due == null) continue;
    final isBeforeToday = dayNumber(due.day) < dayNumber(today);
    if (isBeforeToday) {
      overdue.add(task);
      continue;
    }
    final number = dayNumber(due.day);
    days[number] = due.day;
    byDay.putIfAbsent(number, () => []).add(task);
  }
  final sortedDayNumbers = byDay.keys.toList()..sort();
  return [
    if (overdue.isNotEmpty) ScheduledDay(null, overdue),
    for (final number in sortedDayNumbers) ScheduledDay(days[number], byDay[number]!),
  ];
}

/// The list colour closest in hue to a server's `calendar-color`, e.g. `#D06454FF`; null when it isn't a hex
/// colour. Hue, not RGB distance: the crayons share a saturation, and RGB distance calls Nextcloud's blue teal.
ListColour? nearestListColour(String? hex) {
  final match = RegExp(r'^#?([0-9a-fA-F]{6})([0-9a-fA-F]{2})?$').firstMatch(hex?.trim() ?? '');
  if (match == null) return null;
  final targetHue = _hueOf(int.parse(match.group(1)!, radix: 16));
  if (targetHue == null) return ListColour.blue;
  double distanceTo(ListColour colour) {
    final difference = (targetHue - _hueOf(int.parse(colour.hex.substring(1), radix: 16))!).abs();
    return difference > 180 ? 360 - difference : difference;
  }

  return ListColour.values.reduce((best, colour) => distanceTo(colour) < distanceTo(best) ? colour : best);
}

/// Hue in degrees, or null for a grey, which has none.
double? _hueOf(int rgb) {
  final red = ((rgb >> 16) & 0xff) / 255;
  final green = ((rgb >> 8) & 0xff) / 255;
  final blue = (rgb & 0xff) / 255;
  final largest = [red, green, blue].reduce((first, second) => first > second ? first : second);
  final smallest = [red, green, blue].reduce((first, second) => first < second ? first : second);
  final chroma = largest - smallest;
  if (chroma == 0) return null;
  final sixths = largest == red
      ? ((green - blue) / chroma) % 6
      : largest == green
      ? (blue - red) / chroma + 2
      : (red - green) / chroma + 4;
  return sixths * 60;
}
