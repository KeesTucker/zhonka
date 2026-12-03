import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/data/codecs.dart';
import 'package:zhonka/domain/models.dart';

import '../helpers.dart';

void main() {
  group('codecs', () {
    test('a task round-trips with every field', () {
      final task = TaskItem(
        id: 'u1',
        listId: 'l',
        title: 'Title',
        notes: 'Notes',
        due: TaskDue.at(DateTime(2026, 12, 4, 9, 30)),
        priority: TaskPriority.high,
        isFlagged: true,
        completedAt: DateTime(2026, 12, 3, 8),
        parentId: 'p',
        createdAt: DateTime(2026, 12, 1),
        modifiedAt: DateTime(2026, 12, 2),
        remote: const RemoteTaskCopy(href: '/c/u1.ics', etag: '"9"', calendarData: 'BEGIN:VCALENDAR'),
        pendingChange: PendingChange.update,
      );
      final readBack = taskFromMap(taskToMap(task));
      expect(readBack.title, 'Title');
      expect(readBack.notes, 'Notes');
      expect(readBack.due, task.due);
      expect(readBack.priority, TaskPriority.high);
      expect(readBack.isFlagged, isTrue);
      expect(readBack.completedAt, task.completedAt);
      expect(readBack.parentId, 'p');
      expect(readBack.createdAt, task.createdAt);
      expect(readBack.modifiedAt, task.modifiedAt);
      expect(readBack.remote!.etag, '"9"');
      expect(readBack.remote!.calendarData, 'BEGIN:VCALENDAR');
      expect(readBack.pendingChange, PendingChange.update);
    });

    test('a day-only due date stays on its day', () {
      final task = TaskItem(
        id: 'u',
        listId: 'l',
        title: 't',
        due: TaskDue.day(DateTime(2026, 1, 5)),
        createdAt: DateTime(2026),
        modifiedAt: DateTime(2026),
      );
      final stored = taskToMap(task);
      expect(stored['dueDay'], '2026-01-05');
      expect(taskFromMap(stored).due, TaskDue.day(DateTime(2026, 1, 5)));
      final undated = taskFromMap(taskToMap(task.withDue(null)));
      expect(undated.due, isNull);
      expect(undated.remote, isNull);
    });

    test('unknown enum names fall back', () {
      final list = taskListFromMap({'id': 'l', 'name': 'n', 'colour': 'mauve', 'pending': 'weird'});
      expect(list.colour, ListColour.blue);
      expect(list.pendingChange, PendingChange.none);
    });

    test('a list, the account and the sync status round-trip', () {
      const list = TaskList(
        id: 'l',
        name: 'Home',
        colour: ListColour.pink,
        remoteHref: '/c/',
        pendingChange: PendingChange.update,
      );
      final listBack = taskListFromMap(taskListToMap(list));
      expect(
        (listBack.name, listBack.colour, listBack.remoteHref, listBack.pendingChange),
        ('Home', ListColour.pink, '/c/', PendingChange.update),
      );

      const account = AccountSettings(serverUrl: 'https://x', username: 'kees', calendarHomeHref: '/home/');
      final accountBack = accountFromMap(accountToMap(account));
      expect(
        (accountBack.serverUrl, accountBack.username, accountBack.calendarHomeHref),
        ('https://x', 'kees', '/home/'),
      );

      final failed = SyncStatus(
        phase: SyncPhase.failed,
        lastSyncedAt: DateTime(2026, 12, 3, 8),
        lastErrorMessage: 'no',
      );
      final failedBack = syncStatusFromMap(syncStatusToMap(failed));
      expect(
        (failedBack.phase, failedBack.lastSyncedAt, failedBack.lastErrorMessage),
        (SyncPhase.failed, DateTime(2026, 12, 3, 8), 'no'),
      );
    });

    test('a stored running sync reads back as idle', () {
      expect(syncStatusFromMap(syncStatusToMap(const SyncStatus(phase: SyncPhase.syncing))).phase, SyncPhase.idle);
    });
  });

  group('repositories', () {
    late TestEnv env;
    setUp(() async => env = await TestEnv.create(prepareStoredData: false));
    tearDown(() => env.dispose());

    test('tasks save, list by list and delete', () async {
      final tasks = env.services.tasks;
      var changes = 0;
      tasks.changes.addListener(() => changes++);
      final first = TaskItem(id: 'a', listId: 'l1', title: 'A', createdAt: testNow, modifiedAt: testNow);
      await tasks.saveAll([
        first,
        TaskItem(id: 'b', listId: 'l1', title: 'B', createdAt: testNow, modifiedAt: testNow),
      ]);
      await tasks.save(first.copyWith(listId: 'l2', title: 'A moved'));
      expect(tasks.all().map((task) => task.id), unorderedEquals(['a', 'b']));
      expect(tasks.inList('l1').single.title, 'B');
      expect(tasks.byId('a')!.title, 'A moved');
      expect(tasks.byId('nope'), isNull);
      await tasks.delete('a');
      await tasks.deleteAll(['b']);
      expect(tasks.all(), isEmpty);
      expect(changes, greaterThan(0));
    });

    test('lists sort by name', () async {
      final lists = env.services.lists;
      await lists.save(const TaskList(id: '1', name: 'work', colour: ListColour.blue));
      await lists.save(const TaskList(id: '2', name: 'Home', colour: ListColour.blue));
      expect(lists.all().map((list) => list.name), ['Home', 'work']);
      expect(lists.byId('2')!.name, 'Home');
      expect(lists.byId('3'), isNull);
      await lists.delete('2');
      expect(lists.all(), hasLength(1));
    });

    test('settings hold the account and sync status', () async {
      final settings = env.services.settings;
      expect(settings.account(), isNull);
      expect(settings.syncStatus().phase, SyncPhase.idle);
      await settings.saveAccount(const AccountSettings(serverUrl: 'https://x', username: 'k'));
      await settings.saveSyncStatus(const SyncStatus().failedWith('bad'));
      expect(settings.account()!.username, 'k');
      expect(settings.syncStatus().lastErrorMessage, 'bad');
      await settings.deleteAccount();
      expect(settings.account(), isNull);
    });
  });
}
