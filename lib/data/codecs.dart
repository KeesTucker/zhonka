import '../domain/models.dart';

/// Map codecs for Hive. Times are stored as UTC milliseconds so they survive a time zone change.

int _timeToStored(DateTime time) => time.toUtc().millisecondsSinceEpoch;
DateTime _timeFromStored(Object? stored) => DateTime.fromMillisecondsSinceEpoch(stored as int, isUtc: true).toLocal();
DateTime? _optionalTimeFromStored(Object? stored) => stored == null ? null : _timeFromStored(stored);

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) => values.asNameMap()[name] ?? fallback;

Map taskToMap(TaskItem task) => {
  'id': task.id,
  'listId': task.listId,
  'title': task.title,
  'notes': task.notes,
  // A day-only due date is stored as its date, not an instant, so it stays on the same day in any time zone.
  'dueDay': task.due == null || task.due!.hasTime ? null : _dayToStored(task.due!.day),
  'dueAt': task.due != null && task.due!.hasTime ? _timeToStored(task.due!.moment) : null,
  'priority': task.priority.name,
  'flagged': task.isFlagged,
  'completedAt': task.completedAt == null ? null : _timeToStored(task.completedAt!),
  'parentId': task.parentId,
  'createdAt': _timeToStored(task.createdAt),
  'modifiedAt': _timeToStored(task.modifiedAt),
  'remote': task.remote == null
      ? null
      : {'href': task.remote!.href, 'etag': task.remote!.etag, 'data': task.remote!.calendarData},
  'pending': task.pendingChange.name,
};

TaskItem taskFromMap(Map map) {
  final remote = map['remote'] as Map?;
  final dueDay = map['dueDay'] as String?;
  final dueAt = _optionalTimeFromStored(map['dueAt']);
  return TaskItem(
    id: map['id'] as String,
    listId: map['listId'] as String,
    title: map['title'] as String,
    notes: map['notes'] as String? ?? '',
    due: dueAt != null ? TaskDue.at(dueAt) : (dueDay != null ? TaskDue.day(_dayFromStored(dueDay)) : null),
    priority: _enumByName(TaskPriority.values, map['priority'], TaskPriority.none),
    isFlagged: map['flagged'] as bool? ?? false,
    completedAt: _optionalTimeFromStored(map['completedAt']),
    parentId: map['parentId'] as String?,
    createdAt: _timeFromStored(map['createdAt']),
    modifiedAt: _timeFromStored(map['modifiedAt']),
    remote: remote == null
        ? null
        : RemoteTaskCopy(
            href: remote['href'] as String,
            etag: remote['etag'] as String?,
            calendarData: remote['data'] as String,
          ),
    pendingChange: _enumByName(PendingChange.values, map['pending'], PendingChange.none),
  );
}

String _dayToStored(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

DateTime _dayFromStored(String stored) {
  final parts = stored.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

Map taskListToMap(TaskList list) => {
  'id': list.id,
  'name': list.name,
  'colour': list.colour.name,
  'href': list.remoteHref,
  'pending': list.pendingChange.name,
};

TaskList taskListFromMap(Map map) => TaskList(
  id: map['id'] as String,
  name: map['name'] as String,
  colour: _enumByName(ListColour.values, map['colour'], ListColour.blue),
  remoteHref: map['href'] as String?,
  pendingChange: _enumByName(PendingChange.values, map['pending'], PendingChange.none),
);

Map accountToMap(AccountSettings account) => {
  'serverUrl': account.serverUrl,
  'username': account.username,
  'home': account.calendarHomeHref,
};

AccountSettings accountFromMap(Map map) => AccountSettings(
  serverUrl: map['serverUrl'] as String,
  username: map['username'] as String,
  calendarHomeHref: map['home'] as String?,
);

Map syncStatusToMap(SyncStatus status) => {
  'phase': status.phase.name,
  'lastSyncedAt': status.lastSyncedAt == null ? null : _timeToStored(status.lastSyncedAt!),
  'error': status.lastErrorMessage,
};

/// A sync can't still be running when the app starts, so a stored `syncing` reads back as idle.
SyncStatus syncStatusFromMap(Map map) {
  final storedPhase = _enumByName(SyncPhase.values, map['phase'], SyncPhase.idle);
  return SyncStatus(
    phase: storedPhase == SyncPhase.syncing ? SyncPhase.idle : storedPhase,
    lastSyncedAt: _optionalTimeFromStored(map['lastSyncedAt']),
    lastErrorMessage: map['error'] as String?,
  );
}
