import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../domain/models.dart';
import 'codecs.dart';

/// Hive-backed repositories. Each exposes `changes` so controllers can react to writes made anywhere.

class TaskRepository {
  TaskRepository(this._box);
  final Box<Map> _box;

  Listenable get changes => _box.listenable();

  List<TaskItem> all() => [for (final map in _box.values) taskFromMap(map)];

  List<TaskItem> inList(String listId) => all().where((task) => task.listId == listId).toList();

  TaskItem? byId(String id) {
    final map = _box.get(id);
    return map == null ? null : taskFromMap(map);
  }

  Future<void> save(TaskItem task) => _box.put(task.id, taskToMap(task));

  Future<void> saveAll(Iterable<TaskItem> tasks) => _box.putAll({for (final task in tasks) task.id: taskToMap(task)});

  Future<void> delete(String id) => _box.delete(id);

  Future<void> deleteAll(Iterable<String> ids) => _box.deleteAll(ids);
}

class ListRepository {
  ListRepository(this._box);
  final Box<Map> _box;

  Listenable get changes => _box.listenable();

  /// Sorted by name.
  List<TaskList> all() =>
      [for (final map in _box.values) taskListFromMap(map)]
        ..sort((first, second) => first.name.toLowerCase().compareTo(second.name.toLowerCase()));

  TaskList? byId(String id) {
    final map = _box.get(id);
    return map == null ? null : taskListFromMap(map);
  }

  Future<void> save(TaskList list) => _box.put(list.id, taskListToMap(list));

  Future<void> delete(String id) => _box.delete(id);
}

class SettingsRepository {
  SettingsRepository(this._box);
  final Box<Map> _box;

  static const _accountKey = 'account';
  static const _syncStatusKey = 'syncStatus';

  Listenable get changes => _box.listenable();

  AccountSettings? account() {
    final map = _box.get(_accountKey);
    return map == null ? null : accountFromMap(map);
  }

  Future<void> saveAccount(AccountSettings account) => _box.put(_accountKey, accountToMap(account));

  Future<void> deleteAccount() => _box.delete(_accountKey);

  SyncStatus syncStatus() {
    final map = _box.get(_syncStatusKey);
    return map == null ? const SyncStatus() : syncStatusFromMap(map);
  }

  Future<void> saveSyncStatus(SyncStatus status) => _box.put(_syncStatusKey, syncStatusToMap(status));
}
