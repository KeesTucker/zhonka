import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/caldav.dart';
import '../data/hive_store.dart';
import '../data/repositories.dart';
import '../data/secret_store.dart';
import '../domain/dates.dart';
import '../domain/identifiers.dart';
import '../domain/models.dart';
import 'sync_service.dart';

/// AppServices is the composition root: every repository and service, built once and handed to the UI through
/// `AppScope`.
class AppServices {
  AppServices({
    required HiveStore store,
    required CalDavConnector calDavConnector,
    required SecretStore secretStore,
    this.clock = systemClock,
    Random? random,
    Duration syncDelayAfterEdit = const Duration(seconds: 1),
  }) : random = random ?? Random.secure(),
       tasks = TaskRepository(store.tasks),
       lists = ListRepository(store.lists),
       settings = SettingsRepository(store.settings) {
    sync = SyncService(
      tasks: tasks,
      lists: lists,
      settings: settings,
      secretStore: secretStore,
      calDavConnector: calDavConnector,
      clock: clock,
      random: this.random,
      delayAfterEdit: syncDelayAfterEdit,
    );
    taskEditing = TaskService(tasks, lists, sync, clock, this.random);
    listEditing = ListService(lists, tasks, sync, this.random);
    listSharing = ListSharingService(lists, settings, secretStore, calDavConnector, sync);
    account = AccountService(settings, secretStore, calDavConnector, lists, tasks, sync, this.random);
  }

  // coverage:ignore-start
  static Future<AppServices> production() async {
    final services = AppServices(
      store: await HiveStore.open(),
      calDavConnector: HttpCalDavConnector(http.Client()),
      secretStore: KeystoreSecretStore(),
    );
    await services.prepareStoredData();
    return services;
  }
  // coverage:ignore-end

  final Clock clock;
  final Random random;
  final TaskRepository tasks;
  final ListRepository lists;
  final SettingsRepository settings;
  late final SyncService sync;
  late final TaskService taskEditing;
  late final ListService listEditing;
  late final ListSharingService listSharing;
  late final AccountService account;

  DateTime now() => clock();

  DateTime today() => dateOnly(clock());

  late final _currentDay = ValueNotifier(today());

  /// Fires when [checkForNewDay] finds the date has changed, e.g. when the app resumes the next morning.
  Listenable get dayChanges => _currentDay;

  void checkForNewDay() => _currentDay.value = today();

  /// Fires on any change that can alter what a list screen shows.
  late final Listenable taskViewInputs = Listenable.merge([dayChanges, tasks.changes, lists.changes]);

  /// Gives a fresh install one list, so there is somewhere to add a task before an account is set up.
  Future<void> prepareStoredData() async {
    final hasNoLists = lists.all().isEmpty;
    if (hasNoLists) await listEditing.createList(name: defaultListName, colour: ListColour.blue);
  }

  static const defaultListName = 'Reminders';

  void dispose() => sync.dispose();
}

class TaskService {
  TaskService(this._tasks, this._lists, this._sync, this._clock, this._random);
  final TaskRepository _tasks;
  final ListRepository _lists;
  final SyncService _sync;
  final Clock _clock;
  final Random _random;

  Future<TaskItem> createTask({
    required String listId,
    required String title,
    String notes = '',
    TaskDue? due,
    TaskPriority priority = TaskPriority.none,
    bool isFlagged = false,
    String? parentId,
  }) async {
    final now = _clock();
    final task = TaskItem(
      id: newUuid(_random),
      listId: listId,
      title: title.trim(),
      notes: notes.trim(),
      due: due,
      priority: priority,
      isFlagged: isFlagged,
      parentId: parentId,
      createdAt: now,
      modifiedAt: now,
      pendingChange: PendingChange.create,
    );
    await _tasks.save(task);
    _sync.requestSyncSoon();
    return task;
  }

  /// Saves [edited]. Moving a task to another list moves its subtasks with it, since CalDAV relations only hold
  /// inside one calendar for most clients.
  Future<void> saveTask(TaskItem edited) async {
    final previous = _tasks.byId(edited.id);
    final movedToAnotherList = previous != null && previous.listId != edited.listId;
    final subtasksToMove = movedToAnotherList ? _subtasksOf(edited.id) : const <TaskItem>[];
    await _tasks.saveAll([
      _markedEdited(edited),
      for (final subtask in subtasksToMove) _markedEdited(subtask.copyWith(listId: edited.listId)),
    ]);
    _sync.requestSyncSoon();
  }

  /// Completing a task completes its open subtasks too, as Reminders does. Reopening leaves them alone.
  Future<void> setCompleted(TaskItem task, {required bool isCompleted}) async {
    final now = _clock();
    final completedAt = isCompleted ? now : null;
    final subtasksToComplete = isCompleted
        ? _subtasksOf(task.id).where((subtask) => !subtask.isCompleted)
        : const <TaskItem>[];
    await _tasks.saveAll([
      _markedEdited(task.withCompletedAt(completedAt)),
      for (final subtask in subtasksToComplete) _markedEdited(subtask.withCompletedAt(completedAt)),
    ]);
    _sync.requestSyncSoon();
  }

  /// Deletes [task] and its subtasks.
  Future<void> deleteTask(TaskItem task) async {
    for (final doomed in [task, ..._subtasksOf(task.id)]) {
      if (doomed.isOnServer) {
        await _tasks.save(doomed.copyWith(pendingChange: PendingChange.delete));
      } else {
        await _tasks.delete(doomed.id);
      }
    }
    _sync.requestSyncSoon();
  }

  List<TaskItem> _subtasksOf(String parentId) =>
      _tasks.all().where((task) => task.parentId == parentId && task.pendingChange != PendingChange.delete).toList();

  /// A task the server has never seen stays a create, however many times it is edited before the next sync.
  TaskItem _markedEdited(TaskItem task) {
    final isStillUnsent = task.pendingChange == PendingChange.create || !task.isOnServer;
    return task.copyWith(
      modifiedAt: _clock(),
      pendingChange: isStillUnsent ? PendingChange.create : PendingChange.update,
    );
  }

  /// The list new tasks go into from a view that isn't a list (Today, Flagged, All).
  TaskList? defaultList() => _lists.all().where((list) => list.pendingChange != PendingChange.delete).firstOrNull;
}

class ListService {
  ListService(this._lists, this._tasks, this._sync, this._random);
  final ListRepository _lists;
  final TaskRepository _tasks;
  final SyncService _sync;
  final Random _random;

  Future<TaskList> createList({required String name, required ListColour colour}) async {
    final list = TaskList(id: newUuid(_random), name: name.trim(), colour: colour, pendingChange: PendingChange.create);
    await _lists.save(list);
    _sync.requestSyncSoon();
    return list;
  }

  Future<void> updateList(TaskList list, {required String name, required ListColour colour}) async {
    final isStillUnsent = list.remoteHref == null;
    await _lists.save(
      list.copyWith(
        name: name.trim(),
        colour: colour,
        pendingChange: isStillUnsent ? PendingChange.create : PendingChange.update,
      ),
    );
    _sync.requestSyncSoon();
  }

  /// Deletes [list] and every task in it. On the server, deleting the calendar deletes its tasks.
  Future<void> deleteList(TaskList list) async {
    await _tasks.deleteAll(_tasks.inList(list.id).map((task) => task.id));
    if (list.remoteHref == null) {
      await _lists.delete(list.id);
    } else {
      await _lists.save(list.copyWith(pendingChange: PendingChange.delete));
    }
    _sync.requestSyncSoon();
  }
}

/// ListSharingResult is who a list is shared with, or why the server couldn't say or do so.
final class ListSharingResult {
  const ListSharingResult.succeeded(this.shares) : errorMessage = null;
  const ListSharingResult.failed(String this.errorMessage) : shares = const [];
  final List<RemoteShare> shares;
  final String? errorMessage;
}

/// ListSharingService shares lists with other people on the server. Unlike edits it needs a connection, and
/// nothing about it is stored on the phone.
class ListSharingService {
  ListSharingService(this._lists, this._settings, this._secretStore, this._calDavConnector, this._sync);
  final ListRepository _lists;
  final SettingsRepository _settings;
  final SecretStore _secretStore;
  final CalDavConnector _calDavConnector;
  final SyncService _sync;

  Future<ListSharingResult> peopleWithAccess(String listId) => _runOnServer(
    listId,
    (session, calendarHref) async => ListSharingResult.succeeded(await session.listShares(calendarHref)),
  );

  Future<ListSharingResult> shareList(String listId, {required String username}) async {
    final trimmedUsername = username.trim();
    if (trimmedUsername.isEmpty) return const ListSharingResult.failed('Enter a username');
    final isOwnUsername = trimmedUsername.toLowerCase() == _settings.account()?.username.toLowerCase();
    if (isOwnUsername) return const ListSharingResult.failed('That\'s you. Enter someone else\'s username');

    return _runOnServer(listId, (session, calendarHref) async {
      await session.shareCalendar(calendarHref, username: trimmedUsername);
      final shares = await session.listShares(calendarHref);
      final wasShared = shares.any((share) => share.isWithUser(trimmedUsername));
      return wasShared
          ? ListSharingResult.succeeded(shares)
          : ListSharingResult.failed('There\'s no one called $trimmedUsername on this server');
    });
  }

  Future<ListSharingResult> stopSharingList(String listId, {required String shareeHref}) =>
      _runOnServer(listId, (session, calendarHref) async {
        await session.stopSharingCalendar(calendarHref, shareeHref: shareeHref);
        return ListSharingResult.succeeded(await session.listShares(calendarHref));
      });

  Future<ListSharingResult> _runOnServer(
    String listId,
    Future<ListSharingResult> Function(CalDavSession session, String calendarHref) action,
  ) async {
    final account = _settings.account();
    if (account == null) {
      return const ListSharingResult.failed('Connect an account under Account and sync to share lists.');
    }
    final password = await _secretStore.readPassword();
    if (password == null) return const ListSharingResult.failed('Sign in again: the password is missing.');
    final calendarHref = await _calendarHrefOnceSynced(listId);
    if (calendarHref == null) {
      final syncError = _sync.status().lastErrorMessage;
      return ListSharingResult.failed(syncError ?? 'This list isn\'t on the server yet. Try again soon.');
    }

    final session = _calDavConnector.connect(
      CalDavCredentials(serverUrl: Uri.parse(account.serverUrl), username: account.username, password: password),
    );
    try {
      return await action(session, calendarHref);
    } on CalDavException catch (exception) {
      return ListSharingResult.failed(switch (exception.failure) {
        CalDavFailure.forbidden => 'The server won\'t let you share this list. Usually only its owner can.',
        CalDavFailure.notFound => 'This list is no longer on the server.',
        _ => exception.message,
      });
    }
  }

  /// A list made moments ago may not have been sent yet, so this sends it first.
  Future<String?> _calendarHrefOnceSynced(String listId) async {
    final knownHref = _lists.byId(listId)?.remoteHref;
    if (knownHref != null) return knownHref;
    await _sync.syncNow();
    return _lists.byId(listId)?.remoteHref;
  }
}

class AccountService {
  AccountService(
    this._settings,
    this._secretStore,
    this._calDavConnector,
    this._lists,
    this._tasks,
    this._sync,
    this._random,
  );
  final SettingsRepository _settings;
  final SecretStore _secretStore;
  final CalDavConnector _calDavConnector;
  final ListRepository _lists;
  final TaskRepository _tasks;
  final SyncService _sync;
  final Random _random;

  AccountSettings? current() => _settings.account();

  /// Checks the account by finding its calendar home, then saves it and syncs. Returns an error message, or null
  /// once connected.
  Future<String?> connect({required String serverUrl, required String username, required String password}) async {
    final trimmedServerUrl = serverUrl.trim();
    final trimmedUsername = username.trim();
    if (trimmedServerUrl.isEmpty || trimmedUsername.isEmpty || password.isEmpty) {
      return 'Fill in the server, username and password';
    }
    final serverUri = Uri.tryParse(trimmedServerUrl.contains('://') ? trimmedServerUrl : 'https://$trimmedServerUrl');
    final isWebAddress = serverUri != null && serverUri.hasAuthority && serverUri.scheme.startsWith('http');
    if (!isWebAddress) return 'That server address doesn\'t look right';

    final credentials = CalDavCredentials(serverUrl: serverUri, username: trimmedUsername, password: password);
    final String calendarHomeHref;
    try {
      calendarHomeHref = await _calDavConnector.connect(credentials).discoverCalendarHome();
    } on CalDavException catch (exception) {
      return exception.message;
    }

    await _dropUntouchedStarterList();
    await _secretStore.savePassword(password);
    await _settings.saveAccount(
      AccountSettings(serverUrl: serverUri.toString(), username: trimmedUsername, calendarHomeHref: calendarHomeHref),
    );
    unawaited(_sync.syncNow());
    return null;
  }

  /// Signs out and clears the lists from this phone. They stay on the server.
  Future<void> disconnect() async {
    await _settings.deleteAccount();
    await _secretStore.deletePassword();
    await _settings.saveSyncStatus(const SyncStatus());
    await _tasks.deleteAll(_tasks.all().map((task) => task.id));
    for (final list in _lists.all()) {
      await _lists.delete(list.id);
    }
    await _lists.save(
      TaskList(
        id: newUuid(_random),
        name: AppServices.defaultListName,
        colour: ListColour.blue,
        pendingChange: PendingChange.create,
      ),
    );
  }

  /// The starter list would turn up as an extra empty calendar on the server, so an unused one goes.
  Future<void> _dropUntouchedStarterList() async {
    for (final list in _lists.all()) {
      final isUnsentStarterList = list.remoteHref == null && list.name == AppServices.defaultListName;
      final isEmpty = _tasks.inList(list.id).isEmpty;
      if (isUnsentStarterList && isEmpty) await _lists.delete(list.id);
    }
  }
}
