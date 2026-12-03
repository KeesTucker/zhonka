import 'icalendar.dart';
import 'models.dart';

const productIdentifier = '-//keestucker//zhonka//EN';

/// flaggedPropertyName holds Reminders' flag. iCalendar has no flag, and servers keep X- properties as they are.
const flaggedPropertyName = 'X-ZHONKA-FLAGGED';

/// The VTODO properties a save rewrites. Everything else in the server's copy is kept as it was.
const _ownedPropertyNames = {
  'UID',
  'SUMMARY',
  'DESCRIPTION',
  'DUE',
  'PRIORITY',
  'STATUS',
  'COMPLETED',
  'PERCENT-COMPLETE',
  'CREATED',
  'LAST-MODIFIED',
  'DTSTAMP',
  flaggedPropertyName,
};

/// Reads the first VTODO in [calendarData]; null when there is none (a VEVENT in a mixed calendar).
TaskItem? taskFromCalendarData({
  required String calendarData,
  required String listId,
  required String href,
  required String? etag,
  required DateTime fallbackTime,
}) {
  final calendar = parseIcalendar(calendarData);
  final vtodo = calendar.childrenNamed('VTODO').firstOrNull;
  if (vtodo == null) return null;
  final uid = vtodo.property('UID')?.value;
  if (uid == null || uid.isEmpty) return null;

  final status = vtodo.property('STATUS')?.value.toUpperCase();
  final completedProperty = vtodo.property('COMPLETED');
  final completedAt = completedProperty == null ? null : parseIcalDateTime(completedProperty).moment;
  final isCompleted = completedAt != null || status == 'COMPLETED' || status == 'CANCELLED';
  final createdProperty = vtodo.property('CREATED');
  final createdAt = createdProperty == null ? fallbackTime : parseIcalDateTime(createdProperty).moment;
  final modifiedProperty = vtodo.property('LAST-MODIFIED') ?? vtodo.property('DTSTAMP');
  final modifiedAt = modifiedProperty == null ? createdAt : parseIcalDateTime(modifiedProperty).moment;
  final dueProperty = vtodo.property('DUE');

  return TaskItem(
    id: uid,
    listId: listId,
    title: vtodo.property('SUMMARY')?.textValue ?? '',
    notes: vtodo.property('DESCRIPTION')?.textValue ?? '',
    due: dueProperty == null ? null : parseIcalDateTime(dueProperty).asDue(),
    priority: TaskPriority.fromIcalendarValue(int.tryParse(vtodo.property('PRIORITY')?.value ?? '') ?? 0),
    isFlagged: vtodo.property(flaggedPropertyName)?.value.toUpperCase() == 'TRUE',
    completedAt: isCompleted ? (completedAt ?? modifiedAt) : null,
    parentId: _parentRelation(vtodo)?.value,
    createdAt: createdAt,
    modifiedAt: modifiedAt,
    remote: RemoteTaskCopy(href: href, etag: etag, calendarData: calendarData),
  );
}

/// [task] as a VCALENDAR, built on the server's copy when there is one.
String calendarDataForTask(TaskItem task, {required DateTime now}) {
  final serverCopy = task.remote?.calendarData;
  final calendar = serverCopy == null ? _newCalendar() : parseIcalendar(serverCopy);
  var vtodo = calendar.childrenNamed('VTODO').firstOrNull;
  if (vtodo == null) {
    vtodo = IcalComponent('VTODO');
    calendar.children.add(vtodo);
  }

  final originalStatus = vtodo.property('STATUS')?.value.toUpperCase();
  final keepsInProgressStatus = !task.isCompleted && originalStatus == 'IN-PROCESS';
  final originalCreated = vtodo.property('CREATED');
  vtodo.properties.removeWhere((property) {
    final isStatusProperty = property.name == 'STATUS' || property.name == 'PERCENT-COMPLETE';
    if (isStatusProperty && keepsInProgressStatus) return false;
    return _ownedPropertyNames.contains(property.name) || _isParentRelation(property);
  });

  vtodo.properties.addAll([
    IcalProperty('UID', task.id),
    IcalProperty('DTSTAMP', formatIcalUtc(now)),
    originalCreated ?? IcalProperty('CREATED', formatIcalUtc(task.createdAt)),
    IcalProperty('LAST-MODIFIED', formatIcalUtc(task.modifiedAt)),
    IcalProperty('SUMMARY', escapeIcalText(task.title)),
    if (task.notes.isNotEmpty) IcalProperty('DESCRIPTION', escapeIcalText(task.notes)),
    if (task.due case final due?) _dueProperty(due),
    if (task.priority != TaskPriority.none) IcalProperty('PRIORITY', '${task.priority.icalendarValue}'),
    if (task.isFlagged) const IcalProperty(flaggedPropertyName, 'TRUE'),
    if (task.parentId case final parentId?)
      IcalProperty('RELATED-TO', parentId, parameters: const {'RELTYPE': 'PARENT'}),
    if (task.completedAt case final completedAt?) ...[
      const IcalProperty('STATUS', 'COMPLETED'),
      IcalProperty('COMPLETED', formatIcalUtc(completedAt)),
      const IcalProperty('PERCENT-COMPLETE', '100'),
    ] else if (!keepsInProgressStatus)
      const IcalProperty('STATUS', 'NEEDS-ACTION'),
  ]);
  return serialiseIcalendar(calendar);
}

/// IcalMoment is a parsed DATE or DATE-TIME value.
final class IcalMoment {
  const IcalMoment(this.moment, {required this.hasTime});
  final DateTime moment;
  final bool hasTime;

  TaskDue asDue() => hasTime ? TaskDue.at(moment) : TaskDue.day(moment);
}

/// Parses a DATE or DATE-TIME. UTC values come back in local time.
///
/// A TZID time is read as local wall time: Dart has no time zone database, and the zone is nearly always the
/// phone's own. Zhonka itself writes UTC, so this only affects tasks other clients wrote.
IcalMoment parseIcalDateTime(IcalProperty property) {
  final value = property.value.trim();
  final match = RegExp(r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?(Z)?)?$').firstMatch(value);
  if (match == null) throw IcalFormatException('bad date "$value" in ${property.name}');
  int part(int group) => int.parse(match.group(group) ?? '0');
  final isDateOnly = match.group(4) == null || property.parameters['VALUE']?.toUpperCase() == 'DATE';
  if (isDateOnly) return IcalMoment(DateTime(part(1), part(2), part(3)), hasTime: false);
  final isUtc = match.group(7) != null;
  final moment = isUtc
      ? DateTime.utc(part(1), part(2), part(3), part(4), part(5), part(6)).toLocal()
      : DateTime(part(1), part(2), part(3), part(4), part(5), part(6));
  return IcalMoment(moment, hasTime: true);
}

String formatIcalUtc(DateTime time) {
  final utc = time.toUtc();
  return '${_formatIcalDate(utc)}T${_twoDigits(utc.hour)}${_twoDigits(utc.minute)}${_twoDigits(utc.second)}Z';
}

IcalProperty _dueProperty(TaskDue due) => due.hasTime
    ? IcalProperty('DUE', formatIcalUtc(due.moment))
    : IcalProperty('DUE', _formatIcalDate(due.moment), parameters: const {'VALUE': 'DATE'});

String _formatIcalDate(DateTime time) =>
    '${time.year.toString().padLeft(4, '0')}${_twoDigits(time.month)}${_twoDigits(time.day)}';

String _twoDigits(int value) => value.toString().padLeft(2, '0');

IcalComponent _newCalendar() => IcalComponent(
  'VCALENDAR',
  properties: [const IcalProperty('VERSION', '2.0'), const IcalProperty('PRODID', productIdentifier)],
);

/// RELATED-TO defaults to a parent relation when it has no RELTYPE (RFC 5545 3.2.15).
bool _isParentRelation(IcalProperty property) =>
    property.name == 'RELATED-TO' && (property.parameters['RELTYPE']?.toUpperCase() ?? 'PARENT') == 'PARENT';

IcalProperty? _parentRelation(IcalComponent vtodo) => vtodo.properties.where(_isParentRelation).firstOrNull;
