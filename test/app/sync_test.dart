import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/data/caldav.dart';
import 'package:zhonka/domain/icalendar.dart';
import 'package:zhonka/domain/models.dart';

import '../helpers.dart';

const _tasksCalendarHref = '${testHomeHref}tasks/';

void main() {
  late TestEnv env;
  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  String serverSummaryOf(TaskItem task) {
    final (_, calendarData) = env.server.resource(task.remote!.href)!;
    return parseIcalendar(calendarData).childrenNamed('VTODO').single.property('SUMMARY')!.textValue;
  }

  group('connecting', () {
    test('discovers the account, keeps the password safe and pulls the server lists', () async {
      await env.connect();
      final account = env.services.account.current()!;
      expect(account.calendarHomeHref, testHomeHref);
      expect(account.serverUrl, testServerUrl);
      expect(env.secrets.password, 'secret');
      expect(env.server.lastCredentials!.username, 'kees');
      // The empty starter list would have become an extra calendar, so it went.
      expect(env.services.lists.all().map((list) => list.name), ['Tasks']);
      expect(env.listNamed('Tasks').colour, ListColour.blue);
      expect(env.services.sync.status().lastSyncedAt, testNow);
    });

    test('keeps a starter list that has tasks, and sends it up', () async {
      await env.addTask('Before sync');
      await env.connect();
      expect(env.services.lists.all().map((list) => list.name), unorderedEquals(['Reminders', 'Tasks']));
      expect(env.server.calendars.values.map((calendar) => calendar.displayName), contains('Reminders'));
      expect(env.taskTitled('Before sync').pendingChange, PendingChange.none);
    });

    test('explains bad input and server errors', () async {
      final account = env.services.account;
      expect(await account.connect(serverUrl: '', username: 'k', password: 'p'), isNotNull);
      expect(await account.connect(serverUrl: 'ftp://x', username: 'k', password: 'p'), contains('address'));
      env.server.discoveryFailure = const CalDavException(CalDavFailure.unauthorised, 'Wrong password');
      expect(await account.connect(serverUrl: 'dav.example.com', username: 'k', password: 'p'), 'Wrong password');
      expect(account.current(), isNull);
      expect(env.secrets.password, isNull);
    });

    test('adds https when the address has no scheme', () async {
      expect(await env.services.account.connect(serverUrl: 'dav.example.com', username: 'k', password: 'p'), isNull);
      await env.services.sync.syncNow();
      expect(env.services.account.current()!.serverUrl, 'https://dav.example.com');
    });

    test('signing out clears this phone and starts a fresh list', () async {
      await env.connect();
      await env.addTask('Gone after sign out', listId: env.listNamed('Tasks').id);
      await env.services.account.disconnect();
      expect(env.services.account.current(), isNull);
      expect(env.secrets.password, isNull);
      expect(env.services.tasks.all(), isEmpty);
      expect(env.services.lists.all().single.name, 'Reminders');
      expect(env.server.calendars, hasLength(1));
    });
  });

  group('tasks', () {
    setUp(() => env.connect());

    test('a new task goes up as a new resource', () async {
      final task = await env.addTask('Buy milk', listId: env.listNamed('Tasks').id);
      expect(task.pendingChange, PendingChange.create);
      await env.services.sync.syncNow();
      final synced = env.taskTitled('Buy milk');
      expect(synced.pendingChange, PendingChange.none);
      expect(synced.remote!.href, '$_tasksCalendarHref${task.id}.ics');
      expect(synced.remote!.etag, isNotNull);
      expect(serverSummaryOf(synced), 'Buy milk');
    });

    test('tasks from other clients come down, and so do their edits', () async {
      env.server.addServerTask(_tasksCalendarHref, uid: 'other-1', summary: 'Ring the bank');
      await env.services.sync.syncNow();
      expect(env.taskTitled('Ring the bank').listId, env.listNamed('Tasks').id);

      env.server.addServerTask(_tasksCalendarHref, uid: 'other-1', summary: 'Ring the bank today');
      await env.services.sync.syncNow();
      expect(env.taskTitled('Ring the bank today').id, 'other-1');
      expect(env.server.fetches, 2);

      await env.services.sync.syncNow();
      expect(env.server.fetches, 2, reason: 'nothing changed, so nothing is fetched');
    });

    test('an edit goes up with If-Match and keeps what other clients wrote', () async {
      env.server.addServerTask(_tasksCalendarHref, uid: 'other-1', extraLines: 'RRULE:FREQ=DAILY\r\n');
      await env.services.sync.syncNow();
      final task = env.services.tasks.byId('other-1')!;
      await env.services.taskEditing.saveTask(task.copyWith(title: 'Edited here'));
      expect(env.services.tasks.byId('other-1')!.pendingChange, PendingChange.update);
      await env.services.sync.syncNow();
      final synced = env.services.tasks.byId('other-1')!;
      expect(synced.pendingChange, PendingChange.none);
      expect(serverSummaryOf(synced), 'Edited here');
      expect(env.server.resource(synced.remote!.href)!.$2, contains('RRULE:FREQ=DAILY'));
    });

    test('when both sides edited, the later edit wins', () async {
      env.server.addServerTask(_tasksCalendarHref, uid: 'a', summary: 'A');
      env.server.addServerTask(_tasksCalendarHref, uid: 'b', summary: 'B');
      await env.services.sync.syncNow();

      // Edited here at 09:00 on 3 Dec. The server edit to a is later, the one to b earlier.
      await env.services.taskEditing.saveTask(env.services.tasks.byId('a')!.copyWith(title: 'A here'));
      await env.services.taskEditing.saveTask(env.services.tasks.byId('b')!.copyWith(title: 'B here'));
      env.server.addServerTask(_tasksCalendarHref, uid: 'a', summary: 'A there', lastModified: '20261204T000000Z');
      env.server.addServerTask(_tasksCalendarHref, uid: 'b', summary: 'B there', lastModified: '20261202T000000Z');
      await env.services.sync.syncNow();

      expect(env.services.tasks.byId('a')!.title, 'A there');
      final taskB = env.services.tasks.byId('b')!;
      expect(taskB.title, 'B here');
      expect(taskB.pendingChange, PendingChange.none);
      expect(serverSummaryOf(taskB), 'B here');
    });

    test('a delete here deletes on the server', () async {
      final task = await env.addTask('Throw away', listId: env.listNamed('Tasks').id);
      await env.services.sync.syncNow();
      final href = env.services.tasks.byId(task.id)!.remote!.href;
      await env.services.taskEditing.deleteTask(env.services.tasks.byId(task.id)!);
      expect(env.services.tasks.byId(task.id)!.pendingChange, PendingChange.delete);
      await env.services.sync.syncNow();
      expect(env.services.tasks.byId(task.id), isNull);
      expect(env.server.resource(href), isNull);
    });

    test('a delete elsewhere deletes here, unless it was edited here meanwhile', () async {
      final hrefA = env.server.addServerTask(_tasksCalendarHref, uid: 'a');
      final hrefB = env.server.addServerTask(_tasksCalendarHref, uid: 'b');
      await env.services.sync.syncNow();
      await env.services.taskEditing.saveTask(env.services.tasks.byId('b')!.copyWith(title: 'Kept'));
      env.server.calendars[_tasksCalendarHref]!.resources
        ..remove(hrefA)
        ..remove(hrefB);
      await env.services.sync.syncNow();
      expect(env.services.tasks.byId('a'), isNull);
      final keptTask = env.services.tasks.byId('b')!;
      expect(keptTask.pendingChange, PendingChange.none);
      expect(serverSummaryOf(keptTask), 'Kept');
    });

    test('moving a task to another list moves it on the server, subtasks too', () async {
      final tasksList = env.listNamed('Tasks');
      final homeList = await env.services.listEditing.createList(name: 'Home', colour: ListColour.green);
      final parent = await env.addTask('Parent', listId: tasksList.id);
      await env.addTask('Child', listId: tasksList.id, parentId: parent.id);
      await env.services.sync.syncNow();
      final oldHref = env.services.tasks.byId(parent.id)!.remote!.href;

      await env.services.taskEditing.saveTask(env.services.tasks.byId(parent.id)!.copyWith(listId: homeList.id));
      await env.services.sync.syncNow();

      final movedParent = env.services.tasks.byId(parent.id)!;
      final homeHref = env.listNamed('Home').remoteHref!;
      expect(movedParent.remote!.href, startsWith(homeHref));
      expect(env.taskTitled('Child').listId, homeList.id);
      expect(env.taskTitled('Child').remote!.href, startsWith(homeHref));
      expect(env.server.resource(oldHref), isNull);
      expect(env.server.calendars[_tasksCalendarHref]!.resources, isEmpty);
    });

    test('a server that sends no etag after a write gets its copy fetched by the pull', () async {
      env.server.sendsEtagOnPut = false;
      final task = await env.addTask('No etag', listId: env.listNamed('Tasks').id);
      await env.services.sync.syncNow();
      expect(env.services.tasks.byId(task.id)!.remote!.etag, isNotNull);
      expect(env.server.fetches, 1);
    });

    test('an edit made while its write is in flight is kept for the next sync', () async {
      final task = await env.addTask('First', listId: env.listNamed('Tasks').id);
      env.server.duringPut = () async {
        env.now = testNow.add(const Duration(minutes: 1));
        await env.services.taskEditing.saveTask(env.services.tasks.byId(task.id)!.copyWith(title: 'Second'));
      };
      await env.services.sync.syncNow();
      final synced = env.services.tasks.byId(task.id)!;
      expect(synced.title, 'Second');
      expect(synced.pendingChange, PendingChange.none, reason: 'the second push in the same sync sent it');
      expect(serverSummaryOf(synced), 'Second');
    });

    test('a task deleted while its create is in flight is deleted on the server too', () async {
      final task = await env.addTask('Short-lived', listId: env.listNamed('Tasks').id);
      env.server.duringPut = () => env.services.tasks.delete(task.id);
      await env.services.sync.syncNow();
      expect(env.services.tasks.byId(task.id), isNull);
      expect(env.server.calendars[_tasksCalendarHref]!.resources, isEmpty);
    });

    test('a resource zhonka cannot read is skipped', () async {
      env.server.calendars[_tasksCalendarHref]!.resources['${_tasksCalendarHref}bad.ics'] = ('"x"', 'not ical');
      env.server.addServerTask(_tasksCalendarHref, uid: 'good');
      await env.services.sync.syncNow();
      expect(env.services.tasks.all().map((task) => task.id), ['good']);
      expect(env.services.sync.status().phase, SyncPhase.idle);
    });
  });

  group('lists', () {
    setUp(() => env.connect());

    test('create, rename and delete reach the server', () async {
      final created = await env.services.listEditing.createList(name: 'Shopping', colour: ListColour.lime);
      await env.services.sync.syncNow();
      final href = env.services.lists.byId(created.id)!.remoteHref!;
      expect(env.server.calendars[href]!.displayName, 'Shopping');
      expect(env.server.calendars[href]!.colourHex, ListColour.lime.hex);

      await env.services.listEditing.updateList(
        env.services.lists.byId(created.id)!,
        name: 'Groceries',
        colour: ListColour.pink,
      );
      expect(env.services.lists.byId(created.id)!.pendingChange, PendingChange.update);
      await env.services.sync.syncNow();
      expect(env.server.calendars[href]!.displayName, 'Groceries');
      expect(env.server.calendars[href]!.colourHex, ListColour.pink.hex);

      await env.addTask('Bread', listId: created.id);
      await env.services.listEditing.deleteList(env.services.lists.byId(created.id)!);
      expect(env.services.tasks.all(), isEmpty);
      await env.services.sync.syncNow();
      expect(env.server.calendars.containsKey(href), isFalse);
      expect(env.services.lists.byId(created.id), isNull);
    });

    test('a list never sent is just removed', () async {
      env.server.nextFailure = const CalDavException(CalDavFailure.offline, 'offline');
      final created = await env.services.listEditing.createList(name: 'Offline', colour: ListColour.blue);
      await env.services.listEditing.updateList(created, name: 'Still offline', colour: ListColour.blue);
      expect(env.services.lists.byId(created.id)!.pendingChange, PendingChange.create);
      await env.services.listEditing.deleteList(env.services.lists.byId(created.id)!);
      expect(env.services.lists.byId(created.id), isNull);
    });

    test('renames and deletes from other clients come down', () async {
      env.server.addCalendar('${testHomeHref}other/', displayName: 'Other', colourHex: '#9773D0');
      await env.services.sync.syncNow();
      expect(env.listNamed('Other').colour, ListColour.purple);

      env.server.calendars['${testHomeHref}other/']!.displayName = 'Renamed';
      env.server.calendars[_tasksCalendarHref]!.colourHex = 'not a colour';
      await env.services.sync.syncNow();
      expect(env.listNamed('Renamed').colour, ListColour.purple);
      expect(env.listNamed('Tasks').colour, ListColour.blue);

      env.server.addServerTask('${testHomeHref}other/', uid: 'x');
      await env.services.sync.syncNow();
      env.server.calendars.remove('${testHomeHref}other/');
      await env.services.sync.syncNow();
      expect(env.services.lists.all().map((list) => list.name), ['Tasks']);
      expect(env.services.tasks.byId('x'), isNull);
    });

    test('a list renamed here but deleted elsewhere goes back up with its tasks', () async {
      final tasksList = env.listNamed('Tasks');
      final kept = await env.addTask('Kept', listId: tasksList.id);
      final doomed = await env.addTask('Doomed', listId: tasksList.id);
      await env.services.sync.syncNow();
      await env.services.taskEditing.deleteTask(env.services.tasks.byId(doomed.id)!);
      await env.services.listEditing.updateList(tasksList, name: 'Mine now', colour: tasksList.colour);
      env.server.calendars.remove(_tasksCalendarHref);

      await env.services.sync.syncNow();

      expect(env.services.sync.status().phase, SyncPhase.idle);
      final recreatedList = env.listNamed('Mine now');
      expect(recreatedList.remoteHref, isNot(_tasksCalendarHref));
      expect(env.server.calendars[recreatedList.remoteHref]!.displayName, 'Mine now');
      final keptTask = env.services.tasks.byId(kept.id)!;
      expect(keptTask.remote!.href, startsWith(recreatedList.remoteHref!));
      expect(keptTask.pendingChange, PendingChange.none);
      expect(env.services.tasks.byId(doomed.id), isNull);
    });
  });

  group('sync runs', () {
    test('nothing happens without an account', () async {
      await env.addTask('Local only');
      await env.services.sync.syncNow();
      expect(env.server.puts, 0);
      expect(env.services.sync.hasAccount, isFalse);
    });

    test('a failure is recorded with its message', () async {
      await env.connect();
      env.server.nextFailure = const CalDavException(CalDavFailure.offline, 'Could not reach the server');
      await env.services.sync.syncNow();
      final status = env.services.sync.status();
      expect(status.phase, SyncPhase.failed);
      expect(status.lastErrorMessage, 'Could not reach the server');
      expect(status.lastSyncedAt, testNow);
    });

    test('a missing password asks to sign in again', () async {
      await env.connect();
      env.secrets.password = null;
      await env.services.sync.syncNow();
      expect(env.services.sync.status().lastErrorMessage, contains('Sign in again'));
    });

    test('discovery runs again when the home was never found', () async {
      await env.services.settings.saveAccount(const AccountSettings(serverUrl: testServerUrl, username: 'kees'));
      env.secrets.password = 'secret';
      await env.services.sync.syncNow();
      expect(env.services.account.current()!.calendarHomeHref, testHomeHref);
    });

    test('a request during a sync runs one more sync after it', () async {
      await env.connect();
      final first = env.services.sync.syncNow();
      final second = env.services.sync.syncNow();
      await Future.wait([first, second]);
      expect(env.services.sync.status().phase, SyncPhase.idle);
    });
  });

  test('an edit syncs on its own after the delay', () async {
    final quickEnv = await TestEnv.create(syncDelayAfterEdit: Duration.zero);
    addTearDown(quickEnv.dispose);
    await quickEnv.connect();
    await quickEnv.addTask('Soon', listId: quickEnv.listNamed('Tasks').id);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(quickEnv.taskTitled('Soon').pendingChange, PendingChange.none);
  });
}
