import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zhonka/data/caldav.dart';

final _credentials = CalDavCredentials(
  serverUrl: Uri.parse('https://cloud.example.com/remote.php/dav'),
  username: 'kees',
  password: 'secret',
);

http.Response _multistatus(String responses) => http.Response(
  '<?xml version="1.0"?><d:multistatus xmlns:d="DAV:" xmlns:cal="urn:ietf:params:xml:ns:caldav" '
  'xmlns:x1="http://apple.com/ns/ical/">$responses</d:multistatus>',
  207,
  headers: {'content-type': 'application/xml; charset=utf-8'},
);

String _ok(String href, String props) =>
    '<d:response><d:href>$href</d:href><d:propstat><d:prop>$props</d:prop>'
    '<d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>';

/// A server that answers by "METHOD path" and records every request.
class _RecordingServer {
  _RecordingServer(this.routes);
  final Map<String, http.Response Function(http.Request request)> routes;
  final requests = <http.Request>[];

  late final client = MockClient((request) async {
    requests.add(request);
    final route = routes['${request.method} ${request.url.path}'];
    return route == null ? http.Response('', 404) : route(request);
  });

  CalDavSession get session => HttpCalDavConnector(client).connect(_credentials);
}

void main() {
  test('discovery finds the principal and the calendar home, with Basic auth', () async {
    final server = _RecordingServer({
      'PROPFIND /remote.php/dav': (_) => _multistatus(
        _ok(
          '/remote.php/dav/',
          '<d:current-user-principal><d:href>/remote.php/dav/principals/users/kees/</d:href></d:current-user-principal>',
        ),
      ),
      'PROPFIND /remote.php/dav/principals/users/kees/': (_) => _multistatus(
        _ok(
          '/remote.php/dav/principals/users/kees/',
          '<cal:calendar-home-set><d:href>/remote.php/dav/calendars/kees/</d:href></cal:calendar-home-set>',
        ),
      ),
    });
    expect(await server.session.discoverCalendarHome(), '/remote.php/dav/calendars/kees/');
    final firstRequest = server.requests.first;
    expect(firstRequest.headers['Depth'], '0');
    expect(firstRequest.headers['Authorization'], 'Basic ${base64.encode(utf8.encode('kees:secret'))}');
    expect(firstRequest.body, contains('current-user-principal'));
  });

  test('discovery falls back to .well-known and follows its redirect', () async {
    final server = _RecordingServer({
      'PROPFIND /.well-known/caldav': (_) => http.Response('', 301, headers: {'location': '/dav/'}),
      'PROPFIND /dav/': (_) =>
          _multistatus(_ok('/dav/', '<d:current-user-principal><d:href>/dav/me/</d:href></d:current-user-principal>')),
      'PROPFIND /dav/me/': (_) =>
          _multistatus(_ok('/dav/me/', '<cal:calendar-home-set><d:href>/dav/cals/</d:href></cal:calendar-home-set>')),
    });
    expect(await server.session.discoverCalendarHome(), '/dav/cals/');
  });

  test('discovery explains what went wrong', () async {
    final notCalDav = _RecordingServer({});
    await expectLater(
      notCalDav.session.discoverCalendarHome(),
      throwsA(isA<CalDavException>().having((e) => e.failure, 'failure', CalDavFailure.unexpectedResponse)),
    );

    final wrongPassword = _RecordingServer({'PROPFIND /remote.php/dav': (_) => http.Response('', 401)});
    await expectLater(
      wrongPassword.session.discoverCalendarHome(),
      throwsA(isA<CalDavException>().having((e) => e.failure, 'failure', CalDavFailure.unauthorised)),
    );

    final noHome = _RecordingServer({
      'PROPFIND /remote.php/dav': (_) => _multistatus(
        _ok('/remote.php/dav/', '<d:current-user-principal><d:href>/p/</d:href></d:current-user-principal>'),
      ),
      'PROPFIND /p/': (_) => _multistatus(_ok('/p/', '')),
    });
    await expectLater(noHome.session.discoverCalendarHome(), throwsA(isA<CalDavException>()));

    final offline = HttpCalDavConnector(
      MockClient((_) => throw http.ClientException('no route')),
    ).connect(_credentials);
    await expectLater(
      offline.discoverCalendarHome(),
      throwsA(isA<CalDavException>().having((e) => e.failure, 'failure', CalDavFailure.offline)),
    );
    expect(const CalDavException(CalDavFailure.offline, 'x').toString(), contains('offline'));
  });

  test('a body that is not XML is an unexpected response', () async {
    final server = _RecordingServer({'PROPFIND /remote.php/dav': (_) => http.Response('<html>', 207)});
    await expectLater(server.session.listTaskCalendars('/remote.php/dav'), throwsA(isA<CalDavException>()));
  });

  test('listTaskCalendars keeps calendars that can hold tasks', () async {
    final server = _RecordingServer({
      'PROPFIND /home/': (_) => _multistatus(
        _ok('/home/', '<d:resourcetype><d:collection/></d:resourcetype>') +
            _ok(
              '/home/tasks/',
              '<d:resourcetype><d:collection/><cal:calendar/></d:resourcetype><d:displayname>Tasks</d:displayname>'
                  '<x1:calendar-color>#0082c9</x1:calendar-color>'
                  '<cal:supported-calendar-component-set><cal:comp name="VTODO"/></cal:supported-calendar-component-set>',
            ) +
            _ok(
              '/home/events/',
              '<d:resourcetype><d:collection/><cal:calendar/></d:resourcetype><d:displayname>Events</d:displayname>'
                  '<cal:supported-calendar-component-set><cal:comp name="VEVENT"/></cal:supported-calendar-component-set>',
            ) +
            _ok('/home/any%20thing/', '<d:resourcetype><cal:calendar/></d:resourcetype><d:displayname/>'),
      ),
    });
    final calendars = await server.session.listTaskCalendars('/home/');
    expect(calendars.map((calendar) => calendar.href), ['/home/tasks/', '/home/any%20thing/']);
    expect(calendars.first.displayName, 'Tasks');
    expect(calendars.first.colourHex, '#0082c9');
    expect(calendars.last.displayName, 'any thing');
    expect(server.requests.single.headers['Depth'], '1');
  });

  test('listTaskEtags and fetchTasks read the calendar', () async {
    final server = _RecordingServer({
      'REPORT /home/tasks/': (request) => request.body.contains('calendar-multiget')
          ? _multistatus(
              _ok(
                    '/home/tasks/a.ics',
                    '<d:getetag>"1"</d:getetag><cal:calendar-data>BEGIN:VCALENDAR</cal:calendar-data>',
                  ) +
                  _ok('/home/tasks/broken.ics', '<d:getetag>"2"</d:getetag>'),
            )
          : _multistatus(
              '${_ok('/home/tasks/a.ics', '<d:getetag>"1"</d:getetag>')}'
              '<d:response><d:href>/home/tasks/b.ics</d:href><d:propstat><d:prop><d:getetag/></d:prop>'
              '<d:status>HTTP/1.1 404 Not Found</d:status></d:propstat></d:response>',
            ),
    });
    expect(await server.session.listTaskEtags('/home/tasks/'), {'/home/tasks/a.ics': '"1"'});
    expect(server.requests.single.body, contains('<c:comp-filter name="VTODO"/>'));

    final resources = await server.session.fetchTasks('/home/tasks/', ['/home/tasks/a.ics', '/home/tasks/broken.ics']);
    expect(resources.single.calendarData, 'BEGIN:VCALENDAR');
    expect(resources.single.etag, '"1"');
    expect(server.requests.last.body, contains('<d:href>/home/tasks/a.ics</d:href>'));
  });

  test('fetchTasks batches large requests', () async {
    final server = _RecordingServer({'REPORT /c/': (_) => _multistatus('')});
    await server.session.fetchTasks('/c/', [for (var index = 0; index < 120; index++) '/c/$index.ics']);
    expect(server.requests, hasLength(3));
  });

  test('putTask sends the right precondition and returns the etag', () async {
    final server = _RecordingServer({
      'PUT /c/new.ics': (_) => http.Response('', 201, headers: {'etag': '"7"'}),
      'PUT /c/old.ics': (_) => http.Response('', 412),
    });
    expect(await server.session.putTask('/c/new.ics', 'BEGIN:VCALENDAR'), '"7"');
    final createRequest = server.requests.single;
    expect(createRequest.headers['If-None-Match'], '*');
    expect(createRequest.headers['Content-Type'], 'text/calendar; charset=utf-8');
    expect(createRequest.body, 'BEGIN:VCALENDAR');

    await expectLater(
      server.session.putTask('/c/old.ics', 'x', ifMatchEtag: '"1"'),
      throwsA(isA<CalDavException>().having((e) => e.failure, 'failure', CalDavFailure.changedOnServer)),
    );
    expect(server.requests.last.headers['If-Match'], '"1"');
  });

  test('deleteResource treats a missing resource as deleted', () async {
    final server = _RecordingServer({
      'DELETE /c/a.ics': (_) => http.Response('', 204),
      'DELETE /c/locked.ics': (_) => http.Response('', 500),
    });
    await server.session.deleteResource('/c/a.ics', ifMatchEtag: '"3"');
    expect(server.requests.single.headers['If-Match'], '"3"');
    await server.session.deleteResource('/c/gone.ics');
    expect(server.requests.last.headers.containsKey('If-Match'), isFalse);
    await expectLater(server.session.deleteResource('/c/locked.ics'), throwsA(isA<CalDavException>()));
  });

  test('createTaskCalendar and updateCalendar send escaped names', () async {
    final server = _RecordingServer({
      'MKCALENDAR /home/new/': (_) => http.Response('', 201),
      'PROPPATCH /home/new/': (_) => _multistatus(''),
    });
    await server.session.createTaskCalendar('/home/new/', displayName: 'Bits & bobs', colourHex: '#D06454');
    expect(server.requests.single.body, contains('<d:displayname>Bits &amp; bobs</d:displayname>'));
    expect(server.requests.single.body, contains('<c:comp name="VTODO"/>'));
    await server.session.updateCalendar('/home/new/', displayName: '<Work>', colourHex: '#498BDC');
    expect(server.requests.last.body, contains('&lt;Work&gt;'));
    expect(server.requests.last.body, contains('#498BDC'));
  });
}
