import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/domain/icalendar.dart';
import 'package:zhonka/domain/models.dart';
import 'package:zhonka/domain/vtodo.dart';

final _now = DateTime.utc(2026, 12, 3, 8).toLocal();

TaskItem? _read(String vtodoLines) => taskFromCalendarData(
  calendarData: 'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nBEGIN:VTODO\r\n${vtodoLines}END:VTODO\r\nEND:VCALENDAR\r\n',
  listId: 'list',
  href: '/cal/x.ics',
  etag: '"1"',
  fallbackTime: _now,
);

IcalComponent _vtodoOf(String calendarData) => parseIcalendar(calendarData).childrenNamed('VTODO').single;

void main() {
  group('taskFromCalendarData', () {
    test('reads every field zhonka shows', () {
      final task = _read(
        'UID:u1\r\nSUMMARY:Buy milk\\, eggs\r\nDESCRIPTION:Two litres\\nFull fat\r\nDUE;VALUE=DATE:20261205\r\n'
        'PRIORITY:1\r\n$flaggedPropertyName:TRUE\r\nRELATED-TO:parent-uid\r\nCREATED:20261201T000000Z\r\n'
        'LAST-MODIFIED:20261202T000000Z\r\n',
      )!;
      expect(task.id, 'u1');
      expect(task.title, 'Buy milk, eggs');
      expect(task.notes, 'Two litres\nFull fat');
      expect(task.due, TaskDue.day(DateTime(2026, 12, 5)));
      expect(task.priority, TaskPriority.high);
      expect(task.isFlagged, isTrue);
      expect(task.parentId, 'parent-uid');
      expect(task.createdAt, DateTime.utc(2026, 12, 1).toLocal());
      expect(task.modifiedAt, DateTime.utc(2026, 12, 2).toLocal());
      expect(task.remote!.href, '/cal/x.ics');
      expect(task.remote!.etag, '"1"');
      expect(task.isCompleted, isFalse);
      expect(task.listId, 'list');
    });

    test('reads completion from STATUS or COMPLETED', () {
      expect(_read('UID:a\r\nCOMPLETED:20261202T100000Z\r\n')!.completedAt, DateTime.utc(2026, 12, 2, 10).toLocal());
      final statusOnly = _read('UID:b\r\nSTATUS:COMPLETED\r\nLAST-MODIFIED:20261202T000000Z\r\n')!;
      expect(statusOnly.completedAt, DateTime.utc(2026, 12, 2).toLocal());
      expect(_read('UID:c\r\nSTATUS:CANCELLED\r\n')!.isCompleted, isTrue);
      expect(_read('UID:d\r\nSTATUS:IN-PROCESS\r\n')!.isCompleted, isFalse);
    });

    test('falls back sensibly when fields are missing', () {
      final task = _read('UID:a\r\nDTSTAMP:20261202T000000Z\r\n')!;
      expect(task.title, '');
      expect(task.createdAt, _now);
      expect(task.modifiedAt, DateTime.utc(2026, 12, 2).toLocal());
      expect(_read('UID:b\r\n')!.modifiedAt, _now);
    });

    test('ignores sibling and child relations', () {
      expect(_read('UID:a\r\nRELATED-TO;RELTYPE=SIBLING:x\r\n')!.parentId, isNull);
      expect(_read('UID:a\r\nRELATED-TO;RELTYPE=PARENT:p\r\n')!.parentId, 'p');
    });

    test('returns null without a VTODO or a UID', () {
      expect(
        taskFromCalendarData(
          calendarData: 'BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nUID:e\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n',
          listId: 'l',
          href: 'h',
          etag: null,
          fallbackTime: _now,
        ),
        isNull,
      );
      expect(_read('SUMMARY:no uid\r\n'), isNull);
    });
  });

  group('parseIcalDateTime', () {
    test('reads dates, UTC times and floating times', () {
      final date = parseIcalDateTime(const IcalProperty('DUE', '20261203'));
      expect(date.hasTime, isFalse);
      expect(date.moment, DateTime(2026, 12, 3));
      final utc = parseIcalDateTime(const IcalProperty('DUE', '20261203T090000Z'));
      expect(utc.moment, DateTime.utc(2026, 12, 3, 9).toLocal());
      expect(utc.asDue().hasTime, isTrue);
      final floating = parseIcalDateTime(
        const IcalProperty('DUE', '20261203T0930', parameters: {'TZID': 'Pacific/Auckland'}),
      );
      expect(floating.moment, DateTime(2026, 12, 3, 9, 30));
      final forcedDate = parseIcalDateTime(const IcalProperty('DUE', '20261203T000000', parameters: {'VALUE': 'DATE'}));
      expect(forcedDate.hasTime, isFalse);
    });

    test('rejects garbage', () {
      expect(() => parseIcalDateTime(const IcalProperty('DUE', 'tomorrow')), throwsA(isA<IcalFormatException>()));
    });
  });

  group('calendarDataForTask', () {
    final baseTask = TaskItem(
      id: 'u1',
      listId: 'l',
      title: 'Ring Mum; soon',
      notes: 'About Sunday',
      due: TaskDue.at(DateTime.utc(2026, 12, 4, 20).toLocal()),
      priority: TaskPriority.medium,
      isFlagged: true,
      parentId: 'p1',
      createdAt: DateTime.utc(2026, 12, 1),
      modifiedAt: DateTime.utc(2026, 12, 2),
    );

    test('writes a new calendar with every field', () {
      final vtodo = _vtodoOf(calendarDataForTask(baseTask, now: _now));
      expect(vtodo.property('UID')!.value, 'u1');
      expect(vtodo.property('SUMMARY')!.textValue, 'Ring Mum; soon');
      expect(vtodo.property('DESCRIPTION')!.textValue, 'About Sunday');
      expect(vtodo.property('DUE')!.value, '20261204T200000Z');
      expect(vtodo.property('PRIORITY')!.value, '5');
      expect(vtodo.property(flaggedPropertyName)!.value, 'TRUE');
      expect(vtodo.property('RELATED-TO')!.parameters['RELTYPE'], 'PARENT');
      expect(vtodo.property('STATUS')!.value, 'NEEDS-ACTION');
      expect(vtodo.property('CREATED')!.value, '20261201T000000Z');
      expect(vtodo.property('DTSTAMP')!.value, '20261203T080000Z');
    });

    test('writes a day-only due date and completion', () {
      final task = baseTask.withDue(TaskDue.day(DateTime(2026, 12, 9))).withCompletedAt(DateTime.utc(2026, 12, 3));
      final vtodo = _vtodoOf(calendarDataForTask(task, now: _now));
      expect(vtodo.property('DUE')!.value, '20261209');
      expect(vtodo.property('DUE')!.parameters['VALUE'], 'DATE');
      expect(vtodo.property('STATUS')!.value, 'COMPLETED');
      expect(vtodo.property('COMPLETED')!.value, '20261203T000000Z');
      expect(vtodo.property('PERCENT-COMPLETE')!.value, '100');
    });

    test('keeps what other clients wrote and replaces only its own properties', () {
      const serverCopy =
          'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//other//EN\r\nBEGIN:VTODO\r\nUID:u1\r\nSUMMARY:Old\r\n'
          'CREATED:20200101T000000Z\r\nRRULE:FREQ=WEEKLY\r\nRELATED-TO;RELTYPE=SIBLING:s1\r\nRELATED-TO:old-parent\r\n'
          'X-APPLE-SORT-ORDER:12\r\nBEGIN:VALARM\r\nACTION:DISPLAY\r\nEND:VALARM\r\nEND:VTODO\r\nEND:VCALENDAR\r\n';
      final task = baseTask.withRemote(const RemoteTaskCopy(href: 'h', etag: '"1"', calendarData: serverCopy));
      final calendar = parseIcalendar(calendarDataForTask(task, now: _now));
      final vtodo = calendar.childrenNamed('VTODO').single;
      expect(calendar.property('PRODID')!.value, '-//other//EN');
      expect(vtodo.property('SUMMARY')!.textValue, 'Ring Mum; soon');
      expect(vtodo.propertiesNamed('SUMMARY'), hasLength(1));
      expect(vtodo.property('CREATED')!.value, '20200101T000000Z');
      expect(vtodo.property('RRULE')!.value, 'FREQ=WEEKLY');
      expect(vtodo.property('X-APPLE-SORT-ORDER')!.value, '12');
      expect(vtodo.childrenNamed('VALARM'), hasLength(1));
      final relations = vtodo.propertiesNamed('RELATED-TO').map((property) => property.value);
      expect(relations, containsAll(['s1', 'p1']));
      expect(relations, isNot(contains('old-parent')));
    });

    test('leaves an in-progress status alone while the task is open', () {
      const serverCopy =
          'BEGIN:VCALENDAR\r\nBEGIN:VTODO\r\nUID:u1\r\nSTATUS:IN-PROCESS\r\nPERCENT-COMPLETE:40\r\nEND:VTODO\r\nEND:VCALENDAR\r\n';
      final task = baseTask.withRemote(const RemoteTaskCopy(href: 'h', etag: null, calendarData: serverCopy));
      final vtodo = _vtodoOf(calendarDataForTask(task, now: _now));
      expect(vtodo.propertiesNamed('STATUS').single.value, 'IN-PROCESS');
      expect(vtodo.property('PERCENT-COMPLETE')!.value, '40');
    });

    test('adds a VTODO to a server copy without one, and omits empty fields', () {
      const serverCopy = 'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nEND:VCALENDAR\r\n';
      final plainTask = TaskItem(
        id: 'u2',
        listId: 'l',
        title: 'Plain',
        createdAt: DateTime.utc(2026),
        modifiedAt: DateTime.utc(2026),
        remote: const RemoteTaskCopy(href: 'h', etag: null, calendarData: serverCopy),
      );
      final vtodo = _vtodoOf(calendarDataForTask(plainTask, now: _now));
      for (final omitted in ['DESCRIPTION', 'DUE', 'PRIORITY', flaggedPropertyName, 'RELATED-TO', 'COMPLETED']) {
        expect(vtodo.property(omitted), isNull, reason: omitted);
      }
    });

    test('round-trips through taskFromCalendarData', () {
      final calendarData = calendarDataForTask(baseTask, now: _now);
      final readBack = taskFromCalendarData(
        calendarData: calendarData,
        listId: 'l',
        href: 'h',
        etag: null,
        fallbackTime: _now,
      )!;
      expect(readBack.title, baseTask.title);
      expect(readBack.notes, baseTask.notes);
      expect(readBack.due, baseTask.due);
      expect(readBack.priority, baseTask.priority);
      expect(readBack.isFlagged, isTrue);
      expect(readBack.parentId, 'p1');
    });
  });
}
