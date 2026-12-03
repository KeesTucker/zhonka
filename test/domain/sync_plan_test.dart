import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/domain/models.dart';
import 'package:zhonka/domain/sync_plan.dart';

TaskItem _task(
  String id, {
  String? href,
  String? etag,
  PendingChange pendingChange = PendingChange.none,
  int day = 1,
}) => TaskItem(
  id: id,
  listId: 'l',
  title: id,
  createdAt: DateTime(2026, 12, 1),
  modifiedAt: DateTime(2026, 12, day),
  remote: href == null ? null : RemoteTaskCopy(href: href, etag: etag, calendarData: ''),
  pendingChange: pendingChange,
);

void main() {
  test('planPull fetches new and changed tasks and spots server deletions', () {
    final plan = planPull(
      localTasks: [
        _task('same', href: '/c/same.ics', etag: '"1"'),
        _task('changed', href: '/c/changed.ics', etag: '"1"'),
        _task('changed-but-deleted-here', href: '/c/doomed.ics', etag: '"1"', pendingChange: PendingChange.delete),
        _task('gone', href: '/c/gone.ics', etag: '"1"'),
        _task('gone-but-edited', href: '/c/edited.ics', etag: '"1"', pendingChange: PendingChange.update),
        _task('not-on-server-yet', pendingChange: PendingChange.create),
      ],
      serverEtagsByHref: {'/c/same.ics': '"1"', '/c/changed.ics': '"2"', '/c/doomed.ics': '"2"', '/c/new.ics': '"1"'},
    );
    expect(plan.hrefsToFetch, unorderedEquals(['/c/changed.ics', '/c/new.ics']));
    expect(plan.taskIdsDeletedOnServer, ['gone']);
    expect(plan.taskIdsToRecreate, ['gone-but-edited']);
  });

  group('resolveFetchedTask', () {
    final fetched = _task('t', href: '/c/t.ics', etag: '"2"', day: 5);

    test('takes the server copy when there is nothing local, or no local edit', () {
      expect(resolveFetchedTask(fetchedTask: fetched, localTask: null), same(fetched));
      expect(
        resolveFetchedTask(
          fetchedTask: fetched,
          localTask: _task('t', href: '/c/t.ics', etag: '"1"'),
        ),
        same(fetched),
      );
    });

    test('the later edit wins', () {
      final olderLocalEdit = _task('t', href: '/c/t.ics', etag: '"1"', pendingChange: PendingChange.update, day: 3);
      expect(resolveFetchedTask(fetchedTask: fetched, localTask: olderLocalEdit), same(fetched));

      final newerLocalEdit = _task('t', href: '/c/t.ics', etag: '"1"', pendingChange: PendingChange.create, day: 9);
      final resolved = resolveFetchedTask(fetchedTask: fetched, localTask: newerLocalEdit);
      expect(resolved.modifiedAt, DateTime(2026, 12, 9));
      expect(resolved.remote!.etag, '"2"');
      expect(resolved.pendingChange, PendingChange.update);
    });
  });
}
