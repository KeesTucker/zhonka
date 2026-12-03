import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/domain/dates.dart';
import 'package:zhonka/domain/identifiers.dart';
import 'package:zhonka/domain/models.dart';
import 'package:zhonka/domain/task_views.dart';

final _today = DateTime(2026, 12, 3);
final _now = DateTime(2026, 12, 3, 9);

TaskItem _task(
  String id, {
  TaskDue? due,
  bool isFlagged = false,
  DateTime? completedAt,
  TaskPriority priority = TaskPriority.none,
  String? parentId,
  int createdMinute = 0,
  PendingChange pendingChange = PendingChange.none,
}) => TaskItem(
  id: id,
  listId: 'l',
  title: id,
  due: due,
  isFlagged: isFlagged,
  completedAt: completedAt,
  priority: priority,
  parentId: parentId,
  createdAt: DateTime(2026, 12, 1, 0, createdMinute),
  modifiedAt: DateTime(2026, 12, 1),
  pendingChange: pendingChange,
);

void main() {
  group('belongsInSmartList', () {
    final overdue = _task('overdue', due: TaskDue.day(DateTime(2026, 12, 1)));
    final dueToday = _task('today', due: TaskDue.at(DateTime(2026, 12, 3, 17)));
    final dueLater = _task('later', due: TaskDue.day(DateTime(2026, 12, 9)));
    final undated = _task('undated');
    final flagged = _task('flagged', isFlagged: true);
    final done = _task('done', due: TaskDue.day(_today), isFlagged: true, completedAt: _now);

    List<String> idsIn(SmartList smartList) => [
      for (final task in [overdue, dueToday, dueLater, undated, flagged, done])
        if (belongsInSmartList(task, smartList, today: _today)) task.id,
    ];

    test('today includes overdue tasks', () => expect(idsIn(SmartList.today), ['overdue', 'today']));
    test('scheduled is every open dated task', () {
      expect(idsIn(SmartList.scheduled), ['overdue', 'today', 'later']);
    });
    test(
      'all is every open task',
      () => expect(idsIn(SmartList.all), ['overdue', 'today', 'later', 'undated', 'flagged']),
    );
    test('flagged is open flagged tasks', () => expect(idsIn(SmartList.flagged), ['flagged']));
    test('completed is done tasks', () => expect(idsIn(SmartList.completed), ['done']));
  });

  test('isOverdue uses the time when there is one', () {
    expect(isOverdue(_task('a', due: TaskDue.at(DateTime(2026, 12, 3, 8))), now: _now), isTrue);
    expect(isOverdue(_task('b', due: TaskDue.at(DateTime(2026, 12, 3, 10))), now: _now), isFalse);
    expect(isOverdue(_task('c', due: TaskDue.day(_today)), now: _now), isFalse);
    expect(isOverdue(_task('d', due: TaskDue.day(DateTime(2026, 12, 2))), now: _now), isTrue);
    expect(isOverdue(_task('e'), now: _now), isFalse);
    expect(
      isOverdue(
        _task('f', due: TaskDue.day(DateTime(2026, 12, 2)), completedAt: _now),
        now: _now,
      ),
      isFalse,
    );
  });

  test('isVisible hides tasks waiting to be deleted', () {
    expect(isVisible(_task('a')), isTrue);
    expect(isVisible(_task('b', pendingChange: PendingChange.delete)), isFalse);
  });

  test('sortedForDisplay orders by due date, priority, age, with completed last', () {
    final sorted = sortedForDisplay([
      _task('done-old', completedAt: DateTime(2026, 12, 1)),
      _task('undated-new', createdMinute: 5),
      _task('undated-high', priority: TaskPriority.high, createdMinute: 9),
      _task('due-later', due: TaskDue.day(DateTime(2026, 12, 9))),
      _task('done-new', completedAt: DateTime(2026, 12, 2)),
      _task('due-soon', due: TaskDue.day(DateTime(2026, 12, 4))),
      _task('due-soon-low', due: TaskDue.day(DateTime(2026, 12, 4)), priority: TaskPriority.low),
      _task('undated-old'),
      _task('undated-medium', priority: TaskPriority.medium, createdMinute: 7),
    ]);
    expect(sorted.map((task) => task.id), [
      'due-soon-low',
      'due-soon',
      'due-later',
      'undated-high',
      'undated-medium',
      'undated-old',
      'undated-new',
      'done-new',
      'done-old',
    ]);
  });

  test('nestSubtasks puts subtasks under a parent that is present', () {
    final nested = nestSubtasks([
      _task('parent'),
      _task('child', parentId: 'parent', createdMinute: 1),
      _task('orphan', parentId: 'missing', createdMinute: 2),
      _task('self', parentId: 'self', createdMinute: 3),
    ]);
    expect(nested.map((group) => group.task.id), ['parent', 'orphan', 'self']);
    expect(nested.first.subtasks.single.id, 'child');
    expect(nested[1].subtasks, isEmpty);
  });

  test('groupByDueDay makes an overdue group then one group per day', () {
    final groups = groupByDueDay([
      _task('later', due: TaskDue.day(DateTime(2026, 12, 9))),
      _task('overdue', due: TaskDue.day(DateTime(2026, 11, 30))),
      _task('today', due: TaskDue.at(DateTime(2026, 12, 3, 18))),
      _task('undated'),
      _task('later-too', due: TaskDue.day(DateTime(2026, 12, 9)), createdMinute: 1),
    ], today: _today);
    expect(groups.map((group) => group.day), [null, _today, DateTime(2026, 12, 9)]);
    expect(groups.first.isOverdueGroup, isTrue);
    expect(groups.last.tasks.map((task) => task.id), ['later', 'later-too']);
  });

  test('nearestListColour matches server colours', () {
    expect(nearestListColour('#D06454FF'), ListColour.coral);
    expect(nearestListColour('#0082c9'), ListColour.blue);
    expect(nearestListColour('#ff0000'), ListColour.coral);
    expect(nearestListColour('#00ff00'), ListColour.green);
    expect(nearestListColour('#ff00ff'), ListColour.pink);
    expect(nearestListColour('#808080'), ListColour.blue);
    expect(nearestListColour('not a colour'), isNull);
    expect(nearestListColour(null), isNull);
  });

  test('newUuid makes version 4 UUIDs', () {
    final random = Random(1);
    final first = newUuid(random);
    expect(first, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(newUuid(random), isNot(first));
  });

  test('dates count whole days across DST', () {
    expect(daysBetween(DateTime(2026, 9, 26), DateTime(2026, 9, 28)), 2);
    expect(addDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
    expect(dateOnly(DateTime(2026, 12, 3, 17, 5)), DateTime(2026, 12, 3));
    expect(systemClock().isAfter(DateTime(2026)), isTrue);
  });
}
