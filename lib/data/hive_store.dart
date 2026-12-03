import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// HiveStore opens every box the app uses. Boxes hold plain maps (see codecs.dart), so there are no adapters.
class HiveStore {
  HiveStore._(this.tasks, this.lists, this.settings);

  /// Tasks keyed by UID.
  final Box<Map> tasks;

  /// Lists keyed by local id.
  final Box<Map> lists;

  /// The account and sync status, each under its own key.
  final Box<Map> settings;

  /// [path] is for tests; the app uses the platform documents directory.
  static Future<HiveStore> open({String? path}) async {
    path == null ? await Hive.initFlutter() : Hive.init(path);
    return HiveStore._(
      await Hive.openBox<Map>('tasks'),
      await Hive.openBox<Map>('lists'),
      await Hive.openBox<Map>('settings'),
    );
  }

  Future<void> close() => Hive.close();
}
