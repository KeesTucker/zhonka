import 'dates.dart';

/// TaskPriority follows iCalendar: 1-4 is high, 5 is medium, 6-9 is low and 0 is none.
enum TaskPriority {
  none(0),
  low(9),
  medium(5),
  high(1);

  const TaskPriority(this.icalendarValue);
  final int icalendarValue;

  static TaskPriority fromIcalendarValue(int value) => switch (value) {
    >= 1 && <= 4 => TaskPriority.high,
    5 => TaskPriority.medium,
    >= 6 && <= 9 => TaskPriority.low,
    _ => TaskPriority.none,
  };
}

/// What still has to reach the server for a task or list.
enum PendingChange { none, create, update, delete }

/// TaskDue is a due day, with a time of day when [hasTime].
final class TaskDue {
  const TaskDue.day(DateTime day) : moment = day, hasTime = false;
  const TaskDue.at(this.moment) : hasTime = true;

  /// Midnight local time for a day-only due date.
  final DateTime moment;
  final bool hasTime;

  DateTime get day => dateOnly(moment);

  TaskDue withDay(DateTime newDay) => hasTime
      ? TaskDue.at(DateTime(newDay.year, newDay.month, newDay.day, moment.hour, moment.minute))
      : TaskDue.day(dateOnly(newDay));

  @override
  bool operator ==(Object other) => other is TaskDue && other.moment == moment && other.hasTime == hasTime;

  @override
  int get hashCode => Object.hash(moment, hasTime);
}

/// RemoteTaskCopy is the server's copy of a task, kept so a save only rewrites the properties zhonka owns.
final class RemoteTaskCopy {
  const RemoteTaskCopy({required this.href, required this.etag, required this.calendarData});

  /// Path of the .ics resource on the server.
  final String href;

  /// Null when the server didn't send one after a write; the next sync fetches it.
  final String? etag;
  final String calendarData;
}

final class TaskItem {
  const TaskItem({
    required this.id,
    required this.listId,
    required this.title,
    this.notes = '',
    this.due,
    this.priority = TaskPriority.none,
    this.isFlagged = false,
    this.completedAt,
    this.parentId,
    required this.createdAt,
    required this.modifiedAt,
    this.remote,
    this.pendingChange = PendingChange.none,
  });

  /// The iCalendar UID.
  final String id;
  final String listId;
  final String title;
  final String notes;
  final TaskDue? due;
  final TaskPriority priority;
  final bool isFlagged;
  final DateTime? completedAt;

  /// UID of the parent task when this is a subtask.
  final String? parentId;
  final DateTime createdAt;
  final DateTime modifiedAt;
  final RemoteTaskCopy? remote;
  final PendingChange pendingChange;

  bool get isCompleted => completedAt != null;
  bool get isSubtask => parentId != null;
  bool get isOnServer => remote != null;

  TaskItem copyWith({
    String? listId,
    String? title,
    String? notes,
    TaskPriority? priority,
    bool? isFlagged,
    DateTime? modifiedAt,
    PendingChange? pendingChange,
  }) => TaskItem(
    id: id,
    listId: listId ?? this.listId,
    title: title ?? this.title,
    notes: notes ?? this.notes,
    due: due,
    priority: priority ?? this.priority,
    isFlagged: isFlagged ?? this.isFlagged,
    completedAt: completedAt,
    parentId: parentId,
    createdAt: createdAt,
    modifiedAt: modifiedAt ?? this.modifiedAt,
    remote: remote,
    pendingChange: pendingChange ?? this.pendingChange,
  );

  TaskItem withDue(TaskDue? newDue) => _withNullable(due: newDue);
  TaskItem withCompletedAt(DateTime? newCompletedAt) => _withNullable(completedAt: newCompletedAt);
  TaskItem withParentId(String? newParentId) => _withNullable(parentId: newParentId);
  TaskItem withRemote(RemoteTaskCopy? newRemote) => _withNullable(remote: newRemote);

  static const _unchanged = Object();

  TaskItem _withNullable({
    Object? due = _unchanged,
    Object? completedAt = _unchanged,
    Object? parentId = _unchanged,
    Object? remote = _unchanged,
  }) => TaskItem(
    id: id,
    listId: listId,
    title: title,
    notes: notes,
    due: identical(due, _unchanged) ? this.due : due as TaskDue?,
    priority: priority,
    isFlagged: isFlagged,
    completedAt: identical(completedAt, _unchanged) ? this.completedAt : completedAt as DateTime?,
    parentId: identical(parentId, _unchanged) ? this.parentId : parentId as String?,
    createdAt: createdAt,
    modifiedAt: modifiedAt,
    remote: identical(remote, _unchanged) ? this.remote : remote as RemoteTaskCopy?,
    pendingChange: pendingChange,
  );
}

/// ListColour values match kees-ds's crayon fills, so other CalDAV clients show a close colour.
enum ListColour {
  coral('#D06454'),
  orange('#C57118'),
  lime('#769729'),
  green('#3CA059'),
  teal('#00A394'),
  blue('#498BDC'),
  purple('#9773D0'),
  pink('#C66295');

  const ListColour(this.hex);
  final String hex;
}

final class TaskList {
  const TaskList({
    required this.id,
    required this.name,
    required this.colour,
    this.remoteHref,
    this.pendingChange = PendingChange.none,
  });

  final String id;
  final String name;
  final ListColour colour;

  /// Path of the calendar collection on the server; null until it has been created there.
  final String? remoteHref;
  final PendingChange pendingChange;

  TaskList copyWith({String? name, ListColour? colour, String? remoteHref, PendingChange? pendingChange}) => TaskList(
    id: id,
    name: name ?? this.name,
    colour: colour ?? this.colour,
    remoteHref: remoteHref ?? this.remoteHref,
    pendingChange: pendingChange ?? this.pendingChange,
  );
}

/// The CalDAV account. The password lives in secure storage, not here.
final class AccountSettings {
  const AccountSettings({required this.serverUrl, required this.username, this.calendarHomeHref});

  final String serverUrl;
  final String username;

  /// Found by discovery on the first sync.
  final String? calendarHomeHref;

  AccountSettings withCalendarHomeHref(String href) =>
      AccountSettings(serverUrl: serverUrl, username: username, calendarHomeHref: href);
}

enum SyncPhase { idle, syncing, failed }

final class SyncStatus {
  const SyncStatus({this.phase = SyncPhase.idle, this.lastSyncedAt, this.lastErrorMessage});

  final SyncPhase phase;
  final DateTime? lastSyncedAt;
  final String? lastErrorMessage;

  SyncStatus startedSyncing() => SyncStatus(phase: SyncPhase.syncing, lastSyncedAt: lastSyncedAt);
  SyncStatus finishedAt(DateTime time) => SyncStatus(lastSyncedAt: time);
  SyncStatus failedWith(String message) =>
      SyncStatus(phase: SyncPhase.failed, lastSyncedAt: lastSyncedAt, lastErrorMessage: message);
}

/// The built-in views across every list, as on the Reminders home screen.
enum SmartList { today, scheduled, all, flagged, completed }
