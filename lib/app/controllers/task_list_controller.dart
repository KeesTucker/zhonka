import '../../domain/models.dart';
import '../../domain/task_views.dart';
import '../formatting.dart';
import '../services.dart';
import 'base.dart';
import 'task_rows.dart';

/// TaskListSource is what a list screen shows: one of the smart lists, or a list of the user's.
sealed class TaskListSource {
  const TaskListSource();
}

final class SmartListSource extends TaskListSource {
  const SmartListSource(this.smartList);
  final SmartList smartList;
}

final class UserListSource extends TaskListSource {
  const UserListSource(this.listId);
  final String listId;
}

final class TaskSection {
  const TaskSection({this.heading, this.headingColour, this.isOverdueHeading = false, required this.rows});
  final String? heading;
  final ListColour? headingColour;
  final bool isOverdueHeading;
  final List<TaskRowState> rows;
}

final class TaskListViewState {
  const TaskListViewState({
    required this.title,
    required this.colour,
    required this.sections,
    required this.showsCompleted,
    required this.hiddenCompletedCount,
    required this.canAddTasks,
    required this.userList,
    required this.listWasDeleted,
    required this.justCompletedTaskIds,
  });

  final String title;

  /// Null on smart lists, which use the app's primary colour.
  final ListColour? colour;
  final List<TaskSection> sections;
  final bool showsCompleted;
  final int hiddenCompletedCount;
  final bool canAddTasks;

  /// The list itself, for editing; null on smart lists.
  final TaskList? userList;

  /// True once the list has gone (deleted here or on the server), so the screen can close.
  final bool listWasDeleted;

  /// Tasks ticked off on this screen. They stay in view until the screen closes, so a mis-tap is easy to undo.
  final Set<String> justCompletedTaskIds;

  bool get hasNoTasks => sections.every((section) => section.rows.isEmpty);
  bool get canToggleCompleted => userList != null;

  TaskListViewState withScreenState({bool? showsCompleted, Set<String>? justCompletedTaskIds}) => TaskListViewState(
    title: title,
    colour: colour,
    sections: sections,
    showsCompleted: showsCompleted ?? this.showsCompleted,
    hiddenCompletedCount: hiddenCompletedCount,
    canAddTasks: canAddTasks,
    userList: userList,
    listWasDeleted: listWasDeleted,
    justCompletedTaskIds: justCompletedTaskIds ?? this.justCompletedTaskIds,
  );
}

class TaskListController extends StateController<TaskListViewState> {
  TaskListController(this._services, this.source)
    : super(_buildState(_services, source, showsCompleted: false, justCompletedTaskIds: const {})) {
    watch(_services.taskViewInputs);
  }

  final AppServices _services;
  final TaskListSource source;

  @override
  TaskListViewState rebuildFromSources(TaskListViewState current) => _buildState(
    _services,
    source,
    showsCompleted: current.showsCompleted,
    justCompletedTaskIds: current.justCompletedTaskIds,
  );

  void _rebuildWith({bool? showsCompleted, Set<String>? justCompletedTaskIds}) => emit(
    rebuildFromSources(
      state.withScreenState(showsCompleted: showsCompleted, justCompletedTaskIds: justCompletedTaskIds),
    ),
  );

  void setShowsCompleted(bool showsCompleted) => _rebuildWith(showsCompleted: showsCompleted);

  Future<void> setCompleted(TaskItem task, {required bool isCompleted}) async {
    final justCompletedTaskIds = {...state.justCompletedTaskIds};
    isCompleted ? justCompletedTaskIds.add(task.id) : justCompletedTaskIds.remove(task.id);
    _rebuildWith(justCompletedTaskIds: justCompletedTaskIds);
    await _services.taskEditing.setCompleted(task, isCompleted: isCompleted);
  }

  Future<void> deleteTask(TaskItem task) => _services.taskEditing.deleteTask(task);

  /// Adds a task from the bottom row. On Today it is due today and on Flagged it is flagged, as in Reminders.
  Future<void> quickAdd(String title) async {
    if (title.trim().isEmpty || !state.canAddTasks) return;
    final targetListId = switch (source) {
      UserListSource(:final listId) => listId,
      SmartListSource() => _services.taskEditing.defaultList()?.id,
    };
    if (targetListId == null) return;
    final smartList = switch (source) {
      SmartListSource(:final smartList) => smartList,
      UserListSource() => null,
    };
    await _services.taskEditing.createTask(
      listId: targetListId,
      title: title,
      due: smartList == SmartList.today ? TaskDue.day(_services.today()) : null,
      isFlagged: smartList == SmartList.flagged,
    );
  }

  static TaskListViewState _buildState(
    AppServices services,
    TaskListSource source, {
    required bool showsCompleted,
    required Set<String> justCompletedTaskIds,
  }) {
    final now = services.now();
    final today = services.today();
    final listsById = {
      for (final list in services.lists.all())
        if (list.pendingChange != PendingChange.delete) list.id: list,
    };
    final visibleTasks = services.tasks.all().where(isVisible).toList();
    final hasDefaultList = services.taskEditing.defaultList() != null;

    TaskRowState row(TaskItem task, {required bool showsListName, bool isSubtask = false}) => buildTaskRow(
      task,
      listsById: listsById,
      now: now,
      today: today,
      showsListName: showsListName,
      isSubtask: isSubtask,
    );

    List<TaskRowState> nestedRows(Iterable<TaskItem> tasks, {required bool showsListName}) => [
      for (final group in nestSubtasks(tasks)) ...[
        row(group.task, showsListName: showsListName),
        for (final subtask in group.subtasks) row(subtask, showsListName: false, isSubtask: true),
      ],
    ];

    switch (source) {
      case UserListSource(:final listId):
        final list = listsById[listId];
        final tasksInList = visibleTasks.where((task) => task.listId == listId);
        bool isShown(TaskItem task) => !task.isCompleted || showsCompleted || justCompletedTaskIds.contains(task.id);
        final hiddenCompletedCount = tasksInList.where((task) => !isShown(task)).length;
        return TaskListViewState(
          title: list?.name ?? '',
          colour: list?.colour,
          sections: [TaskSection(rows: nestedRows(tasksInList.where(isShown), showsListName: false))],
          showsCompleted: showsCompleted,
          hiddenCompletedCount: hiddenCompletedCount,
          canAddTasks: list != null,
          userList: list,
          listWasDeleted: list == null,
          justCompletedTaskIds: justCompletedTaskIds,
        );

      case SmartListSource(:final smartList):
        bool belongs(TaskItem task) {
          final wasJustCompleted = task.isCompleted && justCompletedTaskIds.contains(task.id);
          final taskAsShown = wasJustCompleted ? task.withCompletedAt(null) : task;
          return belongsInSmartList(taskAsShown, smartList, today: today);
        }

        final matchingTasks = visibleTasks.where(belongs).toList();
        final sections = switch (smartList) {
          SmartList.scheduled => [
            for (final group in groupByDueDay(matchingTasks, today: today))
              TaskSection(
                heading: group.day == null ? 'Overdue' : describeDay(group.day!, today: today),
                isOverdueHeading: group.isOverdueGroup,
                rows: [for (final task in group.tasks) row(task, showsListName: true)],
              ),
          ],
          SmartList.all => [
            for (final list in listsById.values)
              if (matchingTasks.any((task) => task.listId == list.id))
                TaskSection(
                  heading: list.name,
                  headingColour: list.colour,
                  rows: nestedRows(matchingTasks.where((task) => task.listId == list.id), showsListName: false),
                ),
          ],
          SmartList.today || SmartList.flagged || SmartList.completed => [
            TaskSection(rows: [for (final task in sortedForDisplay(matchingTasks)) row(task, showsListName: true)]),
          ],
        };
        final canAddHere = switch (smartList) {
          SmartList.today || SmartList.flagged || SmartList.all => hasDefaultList,
          SmartList.scheduled || SmartList.completed => false,
        };
        return TaskListViewState(
          title: smartListTitle(smartList),
          colour: null,
          sections: sections,
          showsCompleted: showsCompleted,
          hiddenCompletedCount: 0,
          canAddTasks: canAddHere,
          userList: null,
          listWasDeleted: false,
          justCompletedTaskIds: justCompletedTaskIds,
        );
    }
  }
}
