import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/app/controllers/account_controller.dart';
import 'package:zhonka/app/controllers/home_controller.dart';
import 'package:zhonka/app/controllers/list_editor_controller.dart';
import 'package:zhonka/app/controllers/list_sharing_controller.dart';
import 'package:zhonka/app/controllers/task_detail_controller.dart';
import 'package:zhonka/app/controllers/task_list_controller.dart';
import 'package:zhonka/data/caldav.dart';
import 'package:zhonka/domain/models.dart';

import '../helpers.dart';

void main() {
  late TestEnv env;
  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  /// Lets the repositories' change notifications reach the controllers.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('HomeController', () {
    test('counts smart lists and lists, and follows changes', () async {
      final controller = HomeController(env.services);
      addTearDown(controller.dispose);
      expect(controller.state.smartListCounts[SmartList.today], 0);
      expect(controller.state.smartListCounts.containsKey(SmartList.completed), isFalse);
      expect(controller.state.hasAccount, isFalse);
      expect(controller.state.syncStatusText, 'On this phone only');
      expect(controller.state.defaultListId, env.starterList.id);

      await env.addTask('Due today', due: TaskDue.day(env.services.today()));
      await env.addTask('Flagged', isFlagged: true);
      final done = await env.addTask('Done');
      await env.services.taskEditing.setCompleted(done, isCompleted: true);
      await settle();

      final state = controller.state;
      expect(state.smartListCounts[SmartList.today], 1);
      expect(state.smartListCounts[SmartList.scheduled], 1);
      expect(state.smartListCounts[SmartList.all], 2);
      expect(state.smartListCounts[SmartList.flagged], 1);
      expect(state.lists.single.openTaskCount, 2);
    });

    test('shows sync state once connected', () async {
      final controller = HomeController(env.services);
      addTearDown(controller.dispose);
      await env.connect();
      await controller.syncNow();
      await settle();
      expect(controller.state.hasAccount, isTrue);
      expect(controller.state.syncStatusText, 'Synced 9:00 am');
      expect(controller.state.isSyncing, isFalse);
      env.server.nextFailure = const CalDavException(CalDavFailure.offline, 'Offline');
      await controller.syncNow();
      await settle();
      expect(controller.state.hasSyncFailed, isTrue);
    });
  });

  group('TaskListController', () {
    test('a user list nests subtasks and hides completed tasks until asked', () async {
      final listId = env.starterList.id;
      final parent = await env.addTask('Parent');
      await env.addTask('Child', parentId: parent.id);
      final finished = await env.addTask('Finished');
      await env.services.taskEditing.setCompleted(finished, isCompleted: true);

      final controller = TaskListController(env.services, UserListSource(listId));
      addTearDown(controller.dispose);
      var state = controller.state;
      expect(state.title, 'Reminders');
      expect(state.colour, ListColour.blue);
      expect(state.canAddTasks, isTrue);
      expect(state.canToggleCompleted, isTrue);
      expect(state.sections.single.rows.map((row) => (row.task.title, row.isSubtask)), [
        ('Parent', false),
        ('Child', true),
      ]);
      expect(state.hiddenCompletedCount, 1);

      controller.setShowsCompleted(true);
      state = controller.state;
      expect(state.sections.single.rows.map((row) => row.task.title), contains('Finished'));
      expect(state.hiddenCompletedCount, 0);
    });

    test('a task ticked off stays in view until the screen closes', () async {
      final task = await env.addTask('Tick me');
      final controller = TaskListController(env.services, UserListSource(env.starterList.id));
      addTearDown(controller.dispose);
      await controller.setCompleted(task, isCompleted: true);
      await settle();
      expect(controller.state.sections.single.rows.single.task.isCompleted, isTrue);
      await controller.setCompleted(env.services.tasks.byId(task.id)!, isCompleted: false);
      await settle();
      expect(controller.state.justCompletedTaskIds, isEmpty);

      final today = TaskListController(env.services, const SmartListSource(SmartList.all));
      addTearDown(today.dispose);
      await today.setCompleted(env.services.tasks.byId(task.id)!, isCompleted: true);
      await settle();
      expect(today.state.sections.single.rows.single.task.title, 'Tick me');
    });

    test('quick add puts tasks where the view says', () async {
      final listController = TaskListController(env.services, UserListSource(env.starterList.id));
      final todayController = TaskListController(env.services, const SmartListSource(SmartList.today));
      final flaggedController = TaskListController(env.services, const SmartListSource(SmartList.flagged));
      final scheduledController = TaskListController(env.services, const SmartListSource(SmartList.scheduled));
      for (final controller in [listController, todayController, flaggedController, scheduledController]) {
        addTearDown(controller.dispose);
      }
      await listController.quickAdd('Plain');
      await listController.quickAdd('   ');
      await todayController.quickAdd('For today');
      await flaggedController.quickAdd('Important');
      await scheduledController.quickAdd('Nowhere');
      expect(scheduledController.state.canAddTasks, isFalse);
      expect(env.services.tasks.all(), hasLength(3));
      expect(env.taskTitled('For today').due, TaskDue.day(env.services.today()));
      expect(env.taskTitled('Important').isFlagged, isTrue);
      expect(env.taskTitled('Plain').due, isNull);
    });

    test('smart lists group the way Reminders does', () async {
      final work = await env.services.listEditing.createList(name: 'Work', colour: ListColour.orange);
      final today = env.services.today();
      await env.addTask('Overdue', due: TaskDue.day(today.subtract(const Duration(days: 2))));
      await env.addTask('Tomorrow', due: TaskDue.day(today.add(const Duration(days: 1))), listId: work.id);
      await env.addTask('Undated');
      final done = await env.addTask('Done');
      await env.services.taskEditing.setCompleted(done, isCompleted: true);

      TaskListViewState stateOf(SmartList smartList) {
        final controller = TaskListController(env.services, SmartListSource(smartList));
        addTearDown(controller.dispose);
        return controller.state;
      }

      final scheduled = stateOf(SmartList.scheduled);
      expect(scheduled.title, 'Scheduled');
      expect(scheduled.colour, isNull);
      expect(scheduled.canToggleCompleted, isFalse);
      expect(scheduled.sections.map((section) => section.heading), ['Overdue', 'Tomorrow']);
      expect(scheduled.sections.first.isOverdueHeading, isTrue);
      expect(scheduled.sections.first.rows.single.isOverdue, isTrue);
      expect(scheduled.sections.last.rows.single.listName, 'Work');

      final all = stateOf(SmartList.all);
      expect(all.sections.map((section) => section.heading), ['Reminders', 'Work']);
      expect(all.sections.last.headingColour, ListColour.orange);

      expect(stateOf(SmartList.today).sections.single.rows.single.task.title, 'Overdue');
      expect(stateOf(SmartList.completed).sections.single.rows.single.task.title, 'Done');
      expect(stateOf(SmartList.completed).canAddTasks, isFalse);
      expect(stateOf(SmartList.flagged).hasNoTasks, isTrue);
    });

    test('notices its list being deleted', () async {
      final list = await env.services.listEditing.createList(name: 'Temp', colour: ListColour.teal);
      final task = await env.addTask('In temp', listId: list.id);
      final controller = TaskListController(env.services, UserListSource(list.id));
      addTearDown(controller.dispose);
      await controller.deleteTask(task);
      await env.services.listEditing.deleteList(list);
      await settle();
      expect(controller.state.listWasDeleted, isTrue);
      expect(controller.state.canAddTasks, isFalse);
      await controller.quickAdd('Too late');
      expect(env.services.tasks.all(), isEmpty);
    });

    test('a smart list cannot add when there are no lists', () async {
      await env.services.lists.delete(env.starterList.id);
      final controller = TaskListController(env.services, const SmartListSource(SmartList.today));
      addTearDown(controller.dispose);
      expect(controller.state.canAddTasks, isFalse);
    });
  });

  group('TaskDetailController', () {
    test('creates a task from the draft, and needs a title', () async {
      final controller = TaskDetailController.creating(env.services, listId: env.starterList.id);
      addTearDown(controller.dispose);
      expect(controller.state.isNew, isTrue);
      expect(controller.state.canHaveSubtasks, isFalse);
      expect(await controller.save(), 'Give the task a title');

      controller
        ..setTitle('Book dentist')
        ..setNotes('Ask about Saturdays')
        ..setPriority(TaskPriority.high)
        ..setFlagged(true)
        ..setHasDueDate(true);
      expect(controller.state.dueDayText, 'Today');
      expect(controller.state.hasDueTime, isFalse);
      controller.setHasDueTime(true);
      expect(controller.state.dueTimeText, '10:00 am');
      controller.setDueTime(hour: 14, minute: 30);
      controller.setDueDay(DateTime(2026, 12, 7));
      expect(controller.state.dueDayText, 'Monday');
      expect(controller.timePickerStart, (hour: 14, minute: 30));
      expect(await controller.save(), isNull);

      final saved = env.taskTitled('Book dentist');
      expect(saved.notes, 'Ask about Saturdays');
      expect(saved.priority, TaskPriority.high);
      expect(saved.isFlagged, isTrue);
      expect(saved.due, TaskDue.at(DateTime(2026, 12, 7, 14, 30)));
    });

    test('edits an existing task and manages its subtasks', () async {
      final reminders = env.starterList;
      final other = await env.services.listEditing.createList(name: 'Other', colour: ListColour.lime);
      final task = await env.addTask('Original', listId: reminders.id, due: TaskDue.at(DateTime(2026, 12, 3, 18)));
      final controller = TaskDetailController.existing(env.services, task.id);
      addTearDown(controller.dispose);
      expect(controller.state.canHaveSubtasks, isTrue);
      expect(controller.state.selectedList!.name, 'Reminders');
      expect(controller.state.availableLists.map((list) => list.name), ['Other', 'Reminders']);

      await controller.addSubtask('Sub');
      await controller.addSubtask('  ');
      await settle();
      expect(controller.state.subtasks.single.task.title, 'Sub');
      await controller.setSubtaskCompleted(controller.state.subtasks.single.task, isCompleted: true);
      await settle();
      expect(controller.state.subtasks.single.task.isCompleted, isTrue);

      controller
        ..setTitle('Renamed')
        ..setList(other.id)
        ..setHasDueTime(false);
      expect(controller.state.draft.due, TaskDue.day(DateTime(2026, 12, 3)));
      controller.setHasDueDate(false);
      expect(await controller.save(), isNull);
      final saved = env.services.tasks.byId(task.id)!;
      expect(saved.title, 'Renamed');
      expect(saved.listId, other.id);
      expect(saved.due, isNull);
      expect(env.taskTitled('Sub').listId, other.id, reason: 'subtasks move with their parent');

      await controller.deleteSubtask(env.taskTitled('Sub'));
      await controller.delete();
      await settle();
      expect(controller.state.taskWasDeleted, isTrue);
    });

    test('time defaults stay on the same day late at night', () async {
      env.now = DateTime(2026, 12, 3, 23, 30);
      final controller = TaskDetailController.creating(env.services, listId: env.starterList.id);
      addTearDown(controller.dispose);
      expect(controller.timePickerStart.minute, 0);
      controller.setHasDueTime(true);
      expect(controller.state.draft.due!.moment, DateTime(2026, 12, 3, 23));
      controller.setDueTime(hour: 7, minute: 15);
      expect(controller.state.draft.due!.moment, DateTime(2026, 12, 3, 7, 15));
    });

    test('a subtask cannot have subtasks', () async {
      final parent = await env.addTask('Parent');
      final child = await env.addTask('Child', parentId: parent.id);
      final controller = TaskDetailController.existing(env.services, child.id);
      addTearDown(controller.dispose);
      expect(controller.state.canHaveSubtasks, isFalse);
    });
  });

  group('AccountController', () {
    test('connects, shows the account and signs out', () async {
      env.server.addCalendar('${testHomeHref}tasks/', displayName: 'Tasks');
      final controller = AccountController(env.services);
      addTearDown(controller.dispose);
      expect(controller.state.isConnected, isFalse);

      expect(await controller.connect(), isFalse);
      expect(controller.state.errorMessage, isNotNull);

      controller
        ..setServerUrl(testServerUrl)
        ..setUsername('kees')
        ..setPassword('secret');
      expect(await controller.connect(), isTrue);
      await controller.syncNow();
      await settle();
      expect(controller.state.isConnected, isTrue);
      expect(controller.state.connectedUsername, 'kees');
      expect(controller.state.password, '');
      expect(controller.state.errorMessage, isNull);
      expect(controller.state.syncStatusText, 'Synced 9:00 am');

      await controller.disconnect();
      await settle();
      expect(controller.state.isConnected, isFalse);
    });
  });

  group('ListEditorController', () {
    test('creates, edits and deletes a list', () async {
      final creator = ListEditorController(env.services);
      addTearDown(creator.dispose);
      expect(creator.state.isNew, isTrue);
      expect(await creator.save(), 'Give the list a name');
      creator
        ..setName('Garden')
        ..setColour(ListColour.green);
      expect(await creator.save(), isNull);
      final garden = env.listNamed('Garden');
      expect(garden.colour, ListColour.green);

      final editor = ListEditorController(env.services, list: garden);
      addTearDown(editor.dispose);
      expect(editor.state.name, 'Garden');
      editor.setName('Veges');
      await editor.save();
      expect(env.listNamed('Veges').id, garden.id);
      await editor.delete();
      expect(env.services.lists.byId(garden.id), isNull);
    });
  });

  group('ListSharingController', () {
    test('loads, shares, keeps a failed username and stops sharing', () async {
      await env.connect();
      final controller = ListSharingController(env.services, listId: env.listNamed('Tasks').id);
      addTearDown(controller.dispose);
      expect(controller.state.isLoading, isTrue);
      await controller.load();
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.people, isEmpty);

      controller.setUsername('nan');
      await controller.share();
      expect(controller.state.shareErrorMessage, isNotNull);
      expect(controller.state.username, 'nan');
      controller.setUsername('nana');
      expect(controller.state.shareErrorMessage, isNull);
      await controller.share();
      expect(controller.state.username, '');
      final nana = controller.state.people.single;
      expect((nana.name, nana.accessText), ('Nana Tucker', 'Can edit'));

      env.server.nextFailure = const CalDavException(CalDavFailure.offline, 'Offline');
      expect(await controller.stopSharingWith(nana), 'Offline');
      expect(controller.state.people, hasLength(1));
      expect(await controller.stopSharingWith(nana), isNull);
      expect(controller.state.people, isEmpty);
    });

    test('ignores an answer that comes after the dialog closed', () async {
      await env.connect();
      final controller = ListSharingController(env.services, listId: env.listNamed('Tasks').id);
      final loading = controller.load();
      controller.dispose();
      await loading;
      expect(controller.state.isLoading, isTrue);
    });
  });
}
