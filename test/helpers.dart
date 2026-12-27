import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:zhonka/app/scope.dart';
import 'package:zhonka/app/services.dart';
import 'package:zhonka/data/caldav.dart';
import 'package:zhonka/data/hive_store.dart';
import 'package:zhonka/data/secret_store.dart';
import 'package:zhonka/domain/models.dart';
import 'package:zhonka/ui/theme.dart';

/// Fixed "now" for all tests: Thu 3 Dec 2026, 09:00.
final testNow = DateTime(2026, 12, 3, 9);

const testHomeHref = '/dav/calendars/kees/';
const testServerUrl = 'https://dav.example.com';

class FakeSecretStore implements SecretStore {
  String? password;

  @override
  Future<String?> readPassword() async => password;

  @override
  Future<void> savePassword(String newPassword) async => password = newPassword;

  @override
  Future<void> deletePassword() async => password = null;
}

class FakeCalendar {
  FakeCalendar({required this.displayName, this.colourHex});
  String displayName;
  String? colourHex;

  /// Resource href to (etag, calendar data).
  final resources = <String, (String, String)>{};

  /// Null on a server that can't share calendars.
  List<RemoteShare>? shares = [];
}

/// FakeCalDavServer is an in-memory CalDAV server with the same precondition rules as a real one.
class FakeCalDavServer implements CalDavConnector, CalDavSession {
  final calendars = <String, FakeCalendar>{};
  CalDavCredentials? lastCredentials;

  /// Thrown by the next request instead of running it.
  CalDavException? nextFailure;

  /// Thrown by discovery, for a bad password or address.
  CalDavException? discoveryFailure;

  /// Some servers send no ETag after a PUT.
  bool sendsEtagOnPut = true;

  /// Runs while a PUT is in flight, before the server answers, to edit the task meanwhile.
  Future<void> Function()? duringPut;

  /// Everyone with an account, username to display name.
  final people = {'kees': 'Kees', 'nana': 'Nana Tucker'};

  int discoveries = 0;
  int puts = 0;
  int fetches = 0;
  var _etagCounter = 0;

  String _nextEtag() => '"etag-${++_etagCounter}"';

  void _failIfAsked() {
    final failure = nextFailure;
    if (failure == null) return;
    nextFailure = null;
    throw failure;
  }

  FakeCalendar addCalendar(String href, {String displayName = 'Server list', String? colourHex}) =>
      calendars[href] = FakeCalendar(displayName: displayName, colourHex: colourHex);

  /// Stores a task as another client would and returns its href.
  String addServerTask(
    String calendarHref, {
    required String uid,
    String summary = 'From the server',
    String extraLines = '',
    String lastModified = '20261201T000000Z',
  }) {
    final href = '$calendarHref$uid.ics';
    calendars[calendarHref]!.resources[href] = (
      _nextEtag(),
      'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//other//client//EN\r\nBEGIN:VTODO\r\nUID:$uid\r\n'
          'SUMMARY:$summary\r\nLAST-MODIFIED:$lastModified\r\n${extraLines}END:VTODO\r\nEND:VCALENDAR\r\n',
    );
    return href;
  }

  (String, String)? resource(String href) {
    for (final calendar in calendars.values) {
      final found = calendar.resources[href];
      if (found != null) return found;
    }
    return null;
  }

  @override
  CalDavSession connect(CalDavCredentials credentials) {
    lastCredentials = credentials;
    return this;
  }

  @override
  Future<String> discoverCalendarHome() async {
    discoveries++;
    final failure = discoveryFailure;
    if (failure != null) throw failure;
    return testHomeHref;
  }

  @override
  Future<List<RemoteCalendar>> listTaskCalendars(String homeHref) async {
    _failIfAsked();
    return [
      for (final MapEntry(key: href, value: calendar) in calendars.entries)
        RemoteCalendar(href: href, displayName: calendar.displayName, colourHex: calendar.colourHex),
    ];
  }

  @override
  Future<Map<String, String>> listTaskEtags(String calendarHref) async {
    _failIfAsked();
    return {for (final MapEntry(key: href, value: (etag, _)) in calendars[calendarHref]!.resources.entries) href: etag};
  }

  @override
  Future<List<RemoteTaskResource>> fetchTasks(String calendarHref, List<String> hrefs) async {
    _failIfAsked();
    fetches++;
    final resources = calendars[calendarHref]!.resources;
    return [
      for (final href in hrefs)
        if (resources[href] case (final etag, final data))
          RemoteTaskResource(href: href, etag: etag, calendarData: data),
    ];
  }

  @override
  Future<String?> putTask(String href, String calendarData, {String? ifMatchEtag}) async {
    _failIfAsked();
    puts++;
    final calendarHref = href.substring(0, href.lastIndexOf('/') + 1);
    final calendar = calendars[calendarHref];
    if (calendar == null) throw const CalDavException(CalDavFailure.notFound, 'no such calendar');
    final existing = calendar.resources[href];
    final preconditionFails = ifMatchEtag == null ? existing != null : existing?.$1 != ifMatchEtag;
    if (preconditionFails) throw const CalDavException(CalDavFailure.changedOnServer, 'changed');
    final etag = _nextEtag();
    calendar.resources[href] = (etag, calendarData);
    final editDuringPut = duringPut;
    duringPut = null;
    if (editDuringPut != null) await editDuringPut();
    return sendsEtagOnPut ? etag : null;
  }

  @override
  Future<void> deleteResource(String href, {String? ifMatchEtag}) async {
    _failIfAsked();
    if (calendars.remove(href) != null) return;
    for (final calendar in calendars.values) {
      calendar.resources.remove(href);
    }
  }

  @override
  Future<void> createTaskCalendar(String calendarHref, {required String displayName, required String colourHex}) async {
    _failIfAsked();
    addCalendar(calendarHref, displayName: displayName, colourHex: colourHex);
  }

  @override
  Future<void> updateCalendar(String calendarHref, {required String displayName, required String colourHex}) async {
    _failIfAsked();
    final calendar = calendars[calendarHref];
    if (calendar == null) throw const CalDavException(CalDavFailure.notFound, 'no such calendar');
    calendar
      ..displayName = displayName
      ..colourHex = colourHex;
  }

  @override
  Future<List<RemoteShare>> listShares(String calendarHref) async {
    _failIfAsked();
    final shares = calendars[calendarHref]!.shares;
    if (shares == null) throw const CalDavException(CalDavFailure.notSupported, 'This server can\'t share lists.');
    return [...shares];
  }

  /// Skips an unknown username without an error, as Nextcloud does.
  @override
  Future<void> shareCalendar(String calendarHref, {required String username}) async {
    _failIfAsked();
    final displayName = people[username];
    if (displayName == null) return;
    calendars[calendarHref]!.shares!.add(
      RemoteShare(shareeHref: RemoteShare.userShareeHref(username), displayName: displayName, canEdit: true),
    );
  }

  @override
  Future<void> stopSharingCalendar(String calendarHref, {required String shareeHref}) async {
    _failIfAsked();
    calendars[calendarHref]!.shares!.removeWhere((share) => share.shareeHref == shareeHref);
  }
}

/// TestEnv is a full set of services over a temp Hive store, with fakes for the server and the keystore.
class TestEnv {
  TestEnv._(this.services, this.server, this.secrets, this._store, this._directory, this._clockHolder);

  final AppServices services;
  final FakeCalDavServer server;
  final FakeSecretStore secrets;
  final HiveStore _store;
  final Directory _directory;
  final _ClockHolder _clockHolder;

  DateTime get now => _clockHolder.now;
  set now(DateTime time) => _clockHolder.now = time;

  /// The default [syncDelayAfterEdit] is long enough that no edit-triggered sync fires by itself; tests call
  /// syncNow.
  static Future<TestEnv> create({
    bool prepareStoredData = true,
    Duration syncDelayAfterEdit = const Duration(hours: 1),
  }) async {
    final directory = Directory.systemTemp.createTempSync('zhonka_test');
    final store = await HiveStore.open(path: directory.path);
    final server = FakeCalDavServer();
    final secrets = FakeSecretStore();
    final clockHolder = _ClockHolder(testNow);
    final services = AppServices(
      store: store,
      calDavConnector: server,
      secretStore: secrets,
      clock: () => clockHolder.now,
      random: Random(7),
      syncDelayAfterEdit: syncDelayAfterEdit,
    );
    if (prepareStoredData) await services.prepareStoredData();
    return TestEnv._(services, server, secrets, store, directory, clockHolder);
  }

  Future<void> dispose() async {
    services.dispose();
    await _store.close();
    if (_directory.existsSync()) _directory.deleteSync(recursive: true);
  }

  TaskList get starterList => services.lists.all().single;

  /// Signs in to the fake server (with one empty calendar unless [withCalendar] is false) and syncs.
  Future<void> connect({bool withCalendar = true}) async {
    if (withCalendar) server.addCalendar('${testHomeHref}tasks/', displayName: 'Tasks', colourHex: '#498BDCFF');
    final errorMessage = await services.account.connect(serverUrl: testServerUrl, username: 'kees', password: 'secret');
    expect(errorMessage, isNull);
    await services.sync.syncNow();
  }

  TaskList listNamed(String name) => services.lists.all().singleWhere((list) => list.name == name);

  TaskItem taskTitled(String title) => services.tasks.all().singleWhere((task) => task.title == title);

  Future<TaskItem> addTask(String title, {String? listId, TaskDue? due, bool isFlagged = false, String? parentId}) =>
      services.taskEditing.createTask(
        listId: listId ?? services.taskEditing.defaultList()!.id,
        title: title,
        due: due,
        isFlagged: isFlagged,
        parentId: parentId,
      );
}

class _ClockHolder {
  _ClockHolder(this.now);
  DateTime now;
}

/// Wraps [child] in the app theme and [AppScope], light unless [palette] says otherwise.
Widget harness(AppServices services, Widget child, {HeroPalette palette = HeroPalette.light}) => AppScope(
  services: services,
  child: HeroTheme(
    palette: palette,
    child: MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(palette), home: child),
  ),
);

/// Phone-sized surface for widget and golden tests.
void usePhoneSize(WidgetTester tester, {Size size = const Size(412, 915)}) {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// Lets pending Hive disk writes finish, then settles the UI.
Future<void> settleIO(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  // Each chained write needs a real-time turn plus a pump to resume.
  for (var turn = 0; turn < 5; turn++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Creates a [TestEnv] for a widget test and disposes it afterwards.
Future<TestEnv> widgetEnv(WidgetTester tester, {Future<void> Function(TestEnv env)? seed}) async {
  final env = (await tester.runAsync(TestEnv.create))!;
  // Hive writes made under the fake clock finish only while it is pumped, so close on the fake clock and
  // alternate real delays with pumps.
  addTearDown(() async {
    var isDisposed = false;
    env.dispose().whenComplete(() => isDisposed = true);
    for (var attempt = 0; attempt < 100 && !isDisposed; attempt++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
  });
  if (seed != null) await tester.runAsync(() => seed(env));
  usePhoneSize(tester);
  return env;
}

Future<void> pumpScreen(
  WidgetTester tester,
  TestEnv env,
  Widget child, {
  HeroPalette palette = HeroPalette.light,
}) async {
  await tester.pumpWidget(harness(env.services, child, palette: palette));
  await tester.pumpAndSettle();
}

/// The text field labelled [label].
Finder field(String label) => find.byWidgetPredicate((widget) => widget is HTextField && widget.label == label);

/// The button whose label is [text].
Finder button(String text) => find.widgetWithText(HButton, text);

/// The icon button named [label] (its semantics label; icon buttons have no visible text).
Finder iconButton(String label) => find.byWidgetPredicate((widget) => widget is HIconButton && widget.label == label);

/// Types [text] into the field labelled [label] and submits it.
Future<void> typeAndSubmit(WidgetTester tester, String label, String text) async {
  await tester.enterText(find.descendant(of: field(label), matching: find.byType(EditableText)), text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
}
