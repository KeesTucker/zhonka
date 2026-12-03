import '../../domain/models.dart';
import '../../domain/task_views.dart';
import '../formatting.dart';
import '../services.dart';
import 'base.dart';
import 'task_rows.dart';

/// TaskDraft is the detail screen's unsaved edit of a task.
final class TaskDraft {
  const TaskDraft({
    required this.title,
    required this.notes,
    required this.due,
    required this.priority,
    required this.isFlagged,
    required this.listId,
  });

  TaskDraft.fromTask(TaskItem task)
    : title = task.title,
      notes = task.notes,
      due = task.due,
      priority = task.priority,
      isFlagged = task.isFlagged,
      listId = task.listId;

  final String title;
  final String notes;
  final TaskDue? due;
  final TaskPriority priority;
  final bool isFlagged;
  final String listId;

  TaskDraft copyWith({String? title, String? notes, TaskPriority? priority, bool? isFlagged, String? listId}) =>
      TaskDraft(
        title: title ?? this.title,
        notes: notes ?? this.notes,
        due: due,
        priority: priority ?? this.priority,
        isFlagged: isFlagged ?? this.isFlagged,
        listId: listId ?? this.listId,
      );

  TaskDraft withDue(TaskDue? newDue) =>
      TaskDraft(title: title, notes: notes, due: newDue, priority: priority, isFlagged: isFlagged, listId: listId);
}

final class TaskDetailState {
  const TaskDetailState({
    required this.original,
    required this.draft,
    required this.availableLists,
    required this.subtasks,
    required this.taskWasDeleted,
    required this.today,
  });

  /// Null while creating a new task.
  final TaskItem? original;
  final TaskDraft draft;
  final List<TaskList> availableLists;
  final List<TaskRowState> subtasks;
  final bool taskWasDeleted;
  final DateTime today;

  bool get isNew => original == null;

  /// Subtasks are one level deep, as in Reminders, and need a saved parent to hang from.
  bool get canHaveSubtasks => original != null && !original!.isSubtask;

  bool get hasDueDate => draft.due != null;
  bool get hasDueTime => draft.due?.hasTime ?? false;
  String? get dueDayText => draft.due == null ? null : describeDay(draft.due!.day, today: today);
  String? get dueTimeText => hasDueTime ? describeTime(draft.due!.moment) : null;

  TaskList? get selectedList => availableLists.where((list) => list.id == draft.listId).firstOrNull;

  TaskDetailState withDraft(TaskDraft newDraft) => TaskDetailState(
    original: original,
    draft: newDraft,
    availableLists: availableLists,
    subtasks: subtasks,
    taskWasDeleted: taskWasDeleted,
    today: today,
  );
}

class TaskDetailController extends StateController<TaskDetailState> {
  /// Edits the task [taskId].
  TaskDetailController.existing(this._services, String taskId)
    : _taskId = taskId,
      super(_buildState(_services, taskId: taskId, draft: TaskDraft.fromTask(_services.tasks.byId(taskId)!))) {
    watch(_services.taskViewInputs);
  }

  /// Creates a task in [listId].
  TaskDetailController.creating(this._services, {required String listId})
    : _taskId = null,
      super(
        _buildState(
          _services,
          taskId: null,
          draft: TaskDraft(
            title: '',
            notes: '',
            due: null,
            priority: TaskPriority.none,
            isFlagged: false,
            listId: listId,
          ),
        ),
      ) {
    watch(_services.taskViewInputs);
  }

  final AppServices _services;
  final String? _taskId;

  @override
  TaskDetailState rebuildFromSources(TaskDetailState current) =>
      _buildState(_services, taskId: _taskId, draft: current.draft);

  static TaskDetailState _buildState(AppServices services, {required String? taskId, required TaskDraft draft}) {
    final original = taskId == null ? null : services.tasks.byId(taskId);
    final listsById = {
      for (final list in services.lists.all())
        if (list.pendingChange != PendingChange.delete) list.id: list,
    };
    final subtasks = taskId == null
        ? const <TaskItem>[]
        : services.tasks.all().where((task) => task.parentId == taskId && isVisible(task));
    return TaskDetailState(
      original: original,
      draft: draft,
      availableLists: listsById.values.toList(),
      subtasks: [
        for (final subtask in sortedForDisplay(subtasks))
          buildTaskRow(
            subtask,
            listsById: listsById,
            now: services.now(),
            today: services.today(),
            showsListName: false,
            isSubtask: true,
          ),
      ],
      taskWasDeleted: taskId != null && (original == null || original.pendingChange == PendingChange.delete),
      today: services.today(),
    );
  }

  void _editDraft(TaskDraft Function(TaskDraft draft) change) => emit(state.withDraft(change(state.draft)));

  void setTitle(String title) => _editDraft((draft) => draft.copyWith(title: title));
  void setNotes(String notes) => _editDraft((draft) => draft.copyWith(notes: notes));
  void setPriority(TaskPriority priority) => _editDraft((draft) => draft.copyWith(priority: priority));
  void setFlagged(bool isFlagged) => _editDraft((draft) => draft.copyWith(isFlagged: isFlagged));
  void setList(String listId) => _editDraft((draft) => draft.copyWith(listId: listId));

  /// Turning the date on starts at today, as Reminders does.
  void setHasDueDate(bool hasDueDate) =>
      _editDraft((draft) => draft.withDue(hasDueDate ? TaskDue.day(_services.today()) : null));

  void setDueDay(DateTime day) => _editDraft((draft) => draft.withDue((draft.due ?? TaskDue.day(day)).withDay(day)));

  /// Turning the time on starts at the next whole hour.
  void setHasDueTime(bool hasDueTime) => _editDraft((draft) {
    final day = draft.due?.day ?? _services.today();
    if (!hasDueTime) return draft.withDue(TaskDue.day(day));
    final nextHourOnTheSameDay = (_services.now().hour + 1).clamp(0, 23);
    return draft.withDue(TaskDue.at(DateTime(day.year, day.month, day.day, nextHourOnTheSameDay)));
  });

  void setDueTime({required int hour, required int minute}) => _editDraft((draft) {
    final day = draft.due?.day ?? _services.today();
    return draft.withDue(TaskDue.at(DateTime(day.year, day.month, day.day, hour, minute)));
  });

  /// The time a time picker should open at.
  ({int hour, int minute}) get timePickerStart {
    final moment = state.hasDueTime ? state.draft.due!.moment : _services.now().add(const Duration(hours: 1));
    return (hour: moment.hour, minute: state.hasDueTime ? moment.minute : 0);
  }

  /// Returns an error message, or null once saved.
  Future<String?> save() async {
    final draft = state.draft;
    if (draft.title.trim().isEmpty) return 'Give the task a title';
    final original = state.original;
    if (original == null) {
      await _services.taskEditing.createTask(
        listId: draft.listId,
        title: draft.title,
        notes: draft.notes,
        due: draft.due,
        priority: draft.priority,
        isFlagged: draft.isFlagged,
      );
      return null;
    }
    await _services.taskEditing.saveTask(
      original
          .copyWith(
            title: draft.title.trim(),
            notes: draft.notes.trim(),
            priority: draft.priority,
            isFlagged: draft.isFlagged,
            listId: draft.listId,
          )
          .withDue(draft.due),
    );
    return null;
  }

  Future<void> delete() => _services.taskEditing.deleteTask(state.original!);

  Future<void> addSubtask(String title) async {
    final parent = state.original;
    if (parent == null || title.trim().isEmpty) return;
    await _services.taskEditing.createTask(listId: parent.listId, title: title, parentId: parent.id);
  }

  Future<void> setSubtaskCompleted(TaskItem subtask, {required bool isCompleted}) =>
      _services.taskEditing.setCompleted(subtask, isCompleted: isCompleted);

  Future<void> deleteSubtask(TaskItem subtask) => _services.taskEditing.deleteTask(subtask);
}
