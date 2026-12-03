import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/app/formatting.dart';
import 'package:zhonka/domain/models.dart';

import '../helpers.dart';

void main() {
  late TestEnv env;
  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  test('a fresh install has one list, and preparing again adds no more', () async {
    expect(env.starterList.name, 'Reminders');
    expect(env.starterList.pendingChange, PendingChange.create);
    await env.services.prepareStoredData();
    expect(env.services.lists.all(), hasLength(1));
  });

  test('createTask trims and marks the task for creation', () async {
    final task = await env.services.taskEditing.createTask(
      listId: env.starterList.id,
      title: '  Water plants ',
      notes: ' Ferns too ',
      priority: TaskPriority.low,
    );
    expect(task.title, 'Water plants');
    expect(task.notes, 'Ferns too');
    expect(task.priority, TaskPriority.low);
    expect(task.createdAt, testNow);
    expect(env.services.tasks.byId(task.id)!.pendingChange, PendingChange.create);
  });

  test('an unsent task stays a create however often it is edited', () async {
    final task = await env.addTask('Draft');
    await env.services.taskEditing.saveTask(task.copyWith(title: 'Edited'));
    expect(env.services.tasks.byId(task.id)!.pendingChange, PendingChange.create);
  });

  test('completing a parent completes its open subtasks; reopening leaves them', () async {
    final parent = await env.addTask('Pack');
    final child = await env.addTask('Socks', parentId: parent.id);
    final doneChild = await env.addTask('Shoes', parentId: parent.id);
    final earlier = testNow.subtract(const Duration(days: 1));
    await env.services.tasks.save(env.services.tasks.byId(doneChild.id)!.withCompletedAt(earlier));

    await env.services.taskEditing.setCompleted(parent, isCompleted: true);
    expect(env.services.tasks.byId(parent.id)!.completedAt, testNow);
    expect(env.services.tasks.byId(child.id)!.completedAt, testNow);
    expect(env.services.tasks.byId(doneChild.id)!.completedAt, earlier);

    await env.services.taskEditing.setCompleted(env.services.tasks.byId(parent.id)!, isCompleted: false);
    expect(env.services.tasks.byId(parent.id)!.isCompleted, isFalse);
    expect(env.services.tasks.byId(child.id)!.isCompleted, isTrue);
  });

  test('deleting removes unsent tasks and their subtasks outright', () async {
    final parent = await env.addTask('Parent');
    await env.addTask('Child', parentId: parent.id);
    await env.services.taskEditing.deleteTask(parent);
    expect(env.services.tasks.all(), isEmpty);
  });

  test('defaultList skips lists waiting to be deleted', () async {
    await env.services.lists.save(env.starterList.copyWith(pendingChange: PendingChange.delete, remoteHref: '/c/'));
    expect(env.services.taskEditing.defaultList(), isNull);
  });

  test('checkForNewDay notices midnight', () async {
    var notified = 0;
    env.services.dayChanges.addListener(() => notified++);
    env.services.checkForNewDay();
    expect(notified, 0);
    env.now = testNow.add(const Duration(days: 1));
    env.services.checkForNewDay();
    expect(notified, 1);
    expect(env.services.today(), DateTime(2026, 12, 4));
  });

  group('formatting', () {
    final today = DateTime(2026, 12, 3);

    test('describeDay uses words near today', () {
      expect(describeDay(today, today: today), 'Today');
      expect(describeDay(DateTime(2026, 12, 4), today: today), 'Tomorrow');
      expect(describeDay(DateTime(2026, 12, 2), today: today), 'Yesterday');
      expect(describeDay(DateTime(2026, 12, 7), today: today), 'Monday');
      expect(describeDay(DateTime(2026, 12, 25), today: today), '25 Dec');
      expect(describeDay(DateTime(2027, 1, 20), today: today), '20 Jan 2027');
    });

    test('describeTime uses a 12-hour clock', () {
      expect(describeTime(DateTime(2026, 1, 1, 0, 5)), '12:05 am');
      expect(describeTime(DateTime(2026, 1, 1, 9, 30)), '9:30 am');
      expect(describeTime(DateTime(2026, 1, 1, 12)), '12:00 pm');
      expect(describeTime(DateTime(2026, 1, 1, 17, 45)), '5:45 pm');
    });

    test('describeDue adds the time when there is one', () {
      expect(describeDue(TaskDue.day(today), today: today), 'Today');
      expect(describeDue(TaskDue.at(DateTime(2026, 12, 4, 15)), today: today), 'Tomorrow, 3:00 pm');
    });

    test('describeSyncStatus', () {
      expect(describeSyncStatus(const SyncStatus(), today: today), 'Not synced yet');
      expect(describeSyncStatus(const SyncStatus(phase: SyncPhase.syncing), today: today), 'Syncing…');
      expect(describeSyncStatus(const SyncStatus().failedWith('Offline'), today: today), 'Offline');
      expect(describeSyncStatus(const SyncStatus(phase: SyncPhase.failed), today: today), 'Sync failed');
      expect(
        describeSyncStatus(SyncStatus(lastSyncedAt: DateTime(2026, 12, 3, 8, 15)), today: today),
        'Synced 8:15 am',
      );
      expect(describeSyncStatus(SyncStatus(lastSyncedAt: DateTime(2026, 12, 2, 23)), today: today), 'Synced yesterday');
      expect(describeSyncStatus(SyncStatus(lastSyncedAt: DateTime(2026, 11, 20)), today: today), 'Synced 20 Nov');
    });

    test('smartListTitle names every smart list', () {
      expect(SmartList.values.map(smartListTitle), ['Today', 'Scheduled', 'All', 'Flagged', 'Completed']);
    });
  });
}
