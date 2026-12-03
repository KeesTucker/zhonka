import 'models.dart';

/// PullPlan is what one list's pull must do, worked out from the server's etags before anything is fetched.
final class PullPlan {
  const PullPlan({required this.hrefsToFetch, required this.taskIdsDeletedOnServer, required this.taskIdsToRecreate});

  final List<String> hrefsToFetch;

  /// Tasks another client deleted, with no local edits to keep.
  final List<String> taskIdsDeletedOnServer;

  /// Tasks another client deleted while they had local edits. The edit wins, so they go back up as new.
  final List<String> taskIdsToRecreate;
}

PullPlan planPull({required Iterable<TaskItem> localTasks, required Map<String, String> serverEtagsByHref}) {
  final localTasksByHref = {
    for (final task in localTasks)
      if (task.remote case final remote?) remote.href: task,
  };

  final hrefsToFetch = <String>[];
  serverEtagsByHref.forEach((href, serverEtag) {
    final localTask = localTasksByHref[href];
    if (localTask == null) {
      hrefsToFetch.add(href);
      return;
    }
    final hasChangedOnServer = localTask.remote!.etag != serverEtag;
    final isBeingDeletedHere = localTask.pendingChange == PendingChange.delete;
    if (hasChangedOnServer && !isBeingDeletedHere) hrefsToFetch.add(href);
  });

  final taskIdsDeletedOnServer = <String>[];
  final taskIdsToRecreate = <String>[];
  localTasksByHref.forEach((href, localTask) {
    if (serverEtagsByHref.containsKey(href)) return;
    final hasLocalEdits = localTask.pendingChange == PendingChange.update;
    (hasLocalEdits ? taskIdsToRecreate : taskIdsDeletedOnServer).add(localTask.id);
  });

  return PullPlan(
    hrefsToFetch: hrefsToFetch,
    taskIdsDeletedOnServer: taskIdsDeletedOnServer,
    taskIdsToRecreate: taskIdsToRecreate,
  );
}

/// Merges a task fetched from the server with the local copy. When both changed, the later edit wins whole:
/// merging field by field could pair a title from one edit with a due date from another.
TaskItem resolveFetchedTask({required TaskItem fetchedTask, required TaskItem? localTask}) {
  if (localTask == null) return fetchedTask;
  final hasLocalEdits =
      localTask.pendingChange == PendingChange.update || localTask.pendingChange == PendingChange.create;
  if (!hasLocalEdits) return fetchedTask;
  final serverEditIsNewer = fetchedTask.modifiedAt.isAfter(localTask.modifiedAt);
  if (serverEditIsNewer) return fetchedTask;
  return localTask.withRemote(fetchedTask.remote).copyWith(pendingChange: PendingChange.update);
}
