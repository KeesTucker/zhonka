import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/caldav.dart';
import '../data/repositories.dart';
import '../data/secret_store.dart';
import '../domain/dates.dart';
import '../domain/icalendar.dart';
import '../domain/identifiers.dart';
import '../domain/models.dart';
import '../domain/sync_plan.dart';
import '../domain/task_views.dart';
import '../domain/vtodo.dart';

/// SyncService keeps the local store and the CalDAV server in step. Every edit is saved locally first and marked
/// pending; a sync pushes pending changes, pulls what changed on the server, then pushes again whatever the pull
/// left pending (a local edit that beat a server edit).
class SyncService {
  SyncService({
    required TaskRepository tasks,
    required ListRepository lists,
    required SettingsRepository settings,
    required SecretStore secretStore,
    required CalDavConnector calDavConnector,
    required Clock clock,
    required Random random,
    required Duration delayAfterEdit,
  }) : _tasks = tasks,
       _lists = lists,
       _settings = settings,
       _secretStore = secretStore,
       _calDavConnector = calDavConnector,
       _clock = clock,
       _random = random,
       _delayAfterEdit = delayAfterEdit;

  final TaskRepository _tasks;
  final ListRepository _lists;
  final SettingsRepository _settings;
  final SecretStore _secretStore;
  final CalDavConnector _calDavConnector;
  final Clock _clock;
  final Random _random;
  final Duration _delayAfterEdit;

  Timer? _pendingSyncTimer;
  Future<void>? _runningSync;
  bool _needsAnotherSync = false;

  Listenable get changes => _settings.changes;

  SyncStatus status() => _settings.syncStatus();

  bool get hasAccount => _settings.account() != null;

  /// Syncs shortly after an edit, so a burst of edits goes up together.
  void requestSyncSoon() {
    if (!hasAccount) return;
    _pendingSyncTimer?.cancel();
    _pendingSyncTimer = Timer(_delayAfterEdit, () => unawaited(syncNow()));
  }

  /// Runs a sync. A request during a running sync runs once more after it, so no edit is left behind.
  Future<void> syncNow() async {
    _pendingSyncTimer?.cancel();
    if (_runningSync != null) {
      _needsAnotherSync = true;
      return _runningSync;
    }
    _runningSync = _syncUntilNothingIsLeft();
    try {
      await _runningSync;
    } finally {
      _runningSync = null;
    }
  }

  Future<void> _syncUntilNothingIsLeft() async {
    do {
      _needsAnotherSync = false;
      await _syncOnce();
    } while (_needsAnotherSync);
  }

  Future<void> _syncOnce() async {
    final account = _settings.account();
    if (account == null) return;
    final password = await _secretStore.readPassword();
    if (password == null) {
      await _settings.saveSyncStatus(status().failedWith('Sign in again: the password is missing.'));
      return;
    }

    await _settings.saveSyncStatus(status().startedSyncing());
    try {
      final session = _calDavConnector.connect(
        CalDavCredentials(serverUrl: Uri.parse(account.serverUrl), username: account.username, password: password),
      );
      final calendarHomeHref = await _calendarHome(session, account);
      await _pushListChanges(session, calendarHomeHref);
      await _pullLists(session, calendarHomeHref);
      for (final list in _syncedLists()) {
        await _pushTaskChanges(session, list);
        await _pullTasks(session, list);
        await _pushTaskChanges(session, list);
      }
      await _settings.saveSyncStatus(status().finishedAt(_clock()));
    } on CalDavException catch (exception) {
      await _settings.saveSyncStatus(status().failedWith(exception.message));
    }
  }

  Future<String> _calendarHome(CalDavSession session, AccountSettings account) async {
    final storedHomeHref = account.calendarHomeHref;
    if (storedHomeHref != null) return storedHomeHref;
    final discoveredHomeHref = await session.discoverCalendarHome();
    await _settings.saveAccount(account.withCalendarHomeHref(discoveredHomeHref));
    return discoveredHomeHref;
  }

  Iterable<TaskList> _syncedLists() =>
      _lists.all().where((list) => list.remoteHref != null && list.pendingChange != PendingChange.delete);

  Future<void> _pushListChanges(CalDavSession session, String calendarHomeHref) async {
    for (final list in _lists.all()) {
      switch (list.pendingChange) {
        case PendingChange.none:
          break;
        case PendingChange.delete:
          if (list.remoteHref case final href?) await session.deleteResource(href);
          await _lists.delete(list.id);
        case PendingChange.create:
          final href = '${_asCollection(calendarHomeHref)}${newUuid(_random)}/';
          await session.createTaskCalendar(href, displayName: list.name, colourHex: list.colour.hex);
          await _lists.save(list.copyWith(remoteHref: href, pendingChange: PendingChange.none));
        case PendingChange.update:
          try {
            await session.updateCalendar(list.remoteHref!, displayName: list.name, colourHex: list.colour.hex);
            await _lists.save(list.copyWith(pendingChange: PendingChange.none));
          } on CalDavException catch (exception) {
            if (exception.failure != CalDavFailure.notFound) rethrow;
            await _recreateDeletedList(session, calendarHomeHref, list);
          }
      }
    }
  }

  /// Another client deleted a list that was edited here. The edit wins: the list and its tasks go back up.
  Future<void> _recreateDeletedList(CalDavSession session, String calendarHomeHref, TaskList list) async {
    final href = '${_asCollection(calendarHomeHref)}${newUuid(_random)}/';
    await session.createTaskCalendar(href, displayName: list.name, colourHex: list.colour.hex);
    await _lists.save(list.copyWith(remoteHref: href, pendingChange: PendingChange.none));
    await _tasks.saveAll([
      for (final task in _tasks.inList(list.id))
        if (task.pendingChange != PendingChange.delete)
          task.withRemote(null).copyWith(pendingChange: PendingChange.create),
    ]);
    await _tasks.deleteAll([
      for (final task in _tasks.inList(list.id))
        if (task.pendingChange == PendingChange.delete) task.id,
    ]);
  }

  Future<void> _pullLists(CalDavSession session, String calendarHomeHref) async {
    final remoteCalendars = await session.listTaskCalendars(calendarHomeHref);
    final remoteCalendarsByHref = {for (final calendar in remoteCalendars) calendar.href: calendar};
    final localListsByHref = {for (final list in _lists.all()) ?list.remoteHref: list};

    for (final calendar in remoteCalendars) {
      final localList = localListsByHref[calendar.href];
      final colour = nearestListColour(calendar.colourHex);
      if (localList == null) {
        await _lists.save(
          TaskList(
            id: newUuid(_random),
            name: calendar.displayName,
            colour: colour ?? ListColour.blue,
            remoteHref: calendar.href,
          ),
        );
        continue;
      }
      if (localList.pendingChange != PendingChange.none) continue;
      final hasChangedOnServer =
          localList.name != calendar.displayName || (colour != null && colour != localList.colour);
      if (hasChangedOnServer) await _lists.save(localList.copyWith(name: calendar.displayName, colour: colour));
    }

    for (final MapEntry(key: href, value: localList) in localListsByHref.entries) {
      if (remoteCalendarsByHref.containsKey(href)) continue;
      await _tasks.deleteAll(_tasks.inList(localList.id).map((task) => task.id));
      await _lists.delete(localList.id);
    }
  }

  Future<void> _pushTaskChanges(CalDavSession session, TaskList list) async {
    final collectionHref = _asCollection(list.remoteHref!);
    for (final task in _tasks.inList(list.id)) {
      try {
        await _pushTask(session, task, collectionHref);
      } on CalDavException catch (exception) {
        // Someone else changed it first. The pull fetches their version and works out which edit wins.
        if (exception.failure != CalDavFailure.changedOnServer) rethrow;
      }
    }
  }

  Future<void> _pushTask(CalDavSession session, TaskItem task, String collectionHref) async {
    final remote = task.remote;
    switch (task.pendingChange) {
      case PendingChange.none:
        return;
      case PendingChange.delete:
        if (remote != null) await session.deleteResource(remote.href, ifMatchEtag: null);
        await _tasks.delete(task.id);
        return;
      case PendingChange.create || PendingChange.update:
        final calendarData = calendarDataForTask(task, now: _clock());
        final isMovingFromAnotherList = remote != null && !remote.href.startsWith(collectionHref);
        final isNewHere = remote == null || isMovingFromAnotherList;
        final href = isNewHere ? '$collectionHref${Uri.encodeComponent(task.id)}.ics' : remote.href;
        final etag = await session.putTask(href, calendarData, ifMatchEtag: isNewHere ? null : remote.etag);
        if (isMovingFromAnotherList) await session.deleteResource(remote.href);
        await _recordWrittenTask(task, RemoteTaskCopy(href: href, etag: etag, calendarData: calendarData));
    }
  }

  /// Saves the server's new copy, keeping any edit made while the write was in flight.
  Future<void> _recordWrittenTask(TaskItem sentTask, RemoteTaskCopy remote) async {
    final latestTask = _tasks.byId(sentTask.id);
    if (latestTask == null) {
      // Deleted here while it was being created, so the server copy has to go too.
      await _tasks.save(sentTask.withRemote(remote).copyWith(pendingChange: PendingChange.delete));
      return;
    }
    final wasEditedMeanwhile =
        latestTask.modifiedAt != sentTask.modifiedAt || latestTask.pendingChange == PendingChange.delete;
    if (wasEditedMeanwhile) {
      final pendingChange = latestTask.pendingChange == PendingChange.delete
          ? PendingChange.delete
          : PendingChange.update;
      await _tasks.save(latestTask.withRemote(remote).copyWith(pendingChange: pendingChange));
      return;
    }
    await _tasks.save(sentTask.withRemote(remote).copyWith(pendingChange: PendingChange.none));
  }

  Future<void> _pullTasks(CalDavSession session, TaskList list) async {
    final collectionHref = _asCollection(list.remoteHref!);
    final serverEtagsByHref = await session.listTaskEtags(collectionHref);
    final tasksStoredInThisCalendar = _tasks.all().where(
      (task) => task.remote?.href.startsWith(collectionHref) ?? false,
    );
    final plan = planPull(localTasks: tasksStoredInThisCalendar, serverEtagsByHref: serverEtagsByHref);

    await _tasks.deleteAll(plan.taskIdsDeletedOnServer);
    for (final taskId in plan.taskIdsToRecreate) {
      final task = _tasks.byId(taskId)!;
      await _tasks.save(task.withRemote(null).copyWith(pendingChange: PendingChange.create));
    }
    if (plan.hrefsToFetch.isEmpty) return;

    final fetchedResources = await session.fetchTasks(collectionHref, plan.hrefsToFetch);
    final resolvedTasks = <TaskItem>[];
    for (final resource in fetchedResources) {
      final fetchedTask = _readTask(resource, list.id);
      if (fetchedTask == null) continue;
      resolvedTasks.add(resolveFetchedTask(fetchedTask: fetchedTask, localTask: _tasks.byId(fetchedTask.id)));
    }
    await _tasks.saveAll(resolvedTasks);
  }

  /// A resource zhonka can't read (bad iCalendar, or an event rather than a task) is skipped, not fatal.
  TaskItem? _readTask(RemoteTaskResource resource, String listId) {
    try {
      return taskFromCalendarData(
        calendarData: resource.calendarData,
        listId: listId,
        href: resource.href,
        etag: resource.etag,
        fallbackTime: _clock(),
      );
    } on IcalFormatException {
      return null;
    }
  }

  void dispose() => _pendingSyncTimer?.cancel();
}

String _asCollection(String href) => href.endsWith('/') ? href : '$href/';
