import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/domain/models.dart';

void main() {
  test('TaskPriority maps iCalendar values', () {
    expect(TaskPriority.fromIcalendarValue(0), TaskPriority.none);
    expect(TaskPriority.fromIcalendarValue(3), TaskPriority.high);
    expect(TaskPriority.fromIcalendarValue(5), TaskPriority.medium);
    expect(TaskPriority.fromIcalendarValue(7), TaskPriority.low);
    expect(TaskPriority.fromIcalendarValue(42), TaskPriority.none);
  });

  test('TaskDue keeps the time when moved to another day', () {
    final timed = TaskDue.at(DateTime(2026, 12, 3, 9, 30));
    expect(timed.withDay(DateTime(2026, 12, 7)), TaskDue.at(DateTime(2026, 12, 7, 9, 30)));
    expect(TaskDue.day(DateTime(2026, 12, 3)).withDay(DateTime(2026, 12, 7, 15)), TaskDue.day(DateTime(2026, 12, 7)));
    expect(timed.day, DateTime(2026, 12, 3));
    expect(timed.hashCode, TaskDue.at(DateTime(2026, 12, 3, 9, 30)).hashCode);
    expect(timed == TaskDue.day(DateTime(2026, 12, 3, 9, 30)), isFalse);
  });

  test('TaskItem copies keep or replace each field', () {
    final task = TaskItem(
      id: 'a',
      listId: 'l',
      title: 'Title',
      due: TaskDue.day(DateTime(2026, 12, 3)),
      parentId: 'p',
      completedAt: DateTime(2026, 12, 3),
      createdAt: DateTime(2026),
      modifiedAt: DateTime(2026),
      remote: const RemoteTaskCopy(href: 'h', etag: 'e', calendarData: 'd'),
    );
    final copy = task.copyWith(title: 'New', isFlagged: true);
    expect(copy.title, 'New');
    expect(copy.isFlagged, isTrue);
    expect(copy.due, task.due);
    expect(copy.isSubtask, isTrue);
    expect(copy.isOnServer, isTrue);
    expect(task.withDue(null).due, isNull);
    expect(task.withCompletedAt(null).isCompleted, isFalse);
    expect(task.withParentId(null).isSubtask, isFalse);
    expect(task.withRemote(null).isOnServer, isFalse);
    expect(task.withDue(null).parentId, 'p');
  });

  test('TaskList and AccountSettings copies', () {
    const list = TaskList(id: 'l', name: 'Home', colour: ListColour.blue);
    final renamed = list.copyWith(name: 'House', remoteHref: '/c/');
    expect(renamed.name, 'House');
    expect(renamed.remoteHref, '/c/');
    expect(renamed.colour, ListColour.blue);
    const account = AccountSettings(serverUrl: 'https://x', username: 'kees');
    expect(account.withCalendarHomeHref('/home/').calendarHomeHref, '/home/');
  });

  test('SyncStatus moves through its phases', () {
    final failed = const SyncStatus().startedSyncing().failedWith('boom');
    expect(failed.phase, SyncPhase.failed);
    expect(failed.lastErrorMessage, 'boom');
    final finished = failed.startedSyncing().finishedAt(DateTime(2026, 12, 3));
    expect(finished.phase, SyncPhase.idle);
    expect(finished.lastErrorMessage, isNull);
    expect(finished.lastSyncedAt, DateTime(2026, 12, 3));
  });
}
