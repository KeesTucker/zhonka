import '../../domain/models.dart';
import '../../domain/task_views.dart';
import '../formatting.dart';
import '../services.dart';
import 'base.dart';

final class ListSummary {
  const ListSummary(this.list, this.openTaskCount);
  final TaskList list;
  final int openTaskCount;
}

final class HomeState {
  const HomeState({
    required this.smartListCounts,
    required this.lists,
    required this.hasAccount,
    required this.isSyncing,
    required this.hasSyncFailed,
    required this.syncStatusText,
    required this.defaultListId,
  });

  /// Completed has no count, as in Reminders: it only grows.
  final Map<SmartList, int> smartListCounts;
  final List<ListSummary> lists;
  final bool hasAccount;
  final bool isSyncing;
  final bool hasSyncFailed;
  final String syncStatusText;

  /// Where "New task" puts a task; null when there are no lists.
  final String? defaultListId;
}

class HomeController extends StateController<HomeState> {
  HomeController(this._services) : super(_buildState(_services)) {
    watch(_services.taskViewInputs);
    watch(_services.sync.changes);
  }

  final AppServices _services;

  @override
  HomeState rebuildFromSources(HomeState current) => _buildState(_services);

  static HomeState _buildState(AppServices services) {
    final today = services.today();
    final visibleTasks = services.tasks.all().where(isVisible).toList();
    final visibleLists = services.lists.all().where((list) => list.pendingChange != PendingChange.delete);
    final syncStatus = services.sync.status();
    int countIn(SmartList smartList) =>
        visibleTasks.where((task) => belongsInSmartList(task, smartList, today: today)).length;

    return HomeState(
      smartListCounts: {
        for (final smartList in SmartList.values)
          if (smartList != SmartList.completed) smartList: countIn(smartList),
      },
      lists: [
        for (final list in visibleLists)
          ListSummary(list, visibleTasks.where((task) => task.listId == list.id && !task.isCompleted).length),
      ],
      hasAccount: services.sync.hasAccount,
      isSyncing: syncStatus.phase == SyncPhase.syncing,
      hasSyncFailed: syncStatus.phase == SyncPhase.failed,
      syncStatusText: services.sync.hasAccount ? describeSyncStatus(syncStatus, today: today) : 'On this phone only',
      defaultListId: services.taskEditing.defaultList()?.id,
    );
  }

  Future<void> syncNow() => _services.sync.syncNow();
}
