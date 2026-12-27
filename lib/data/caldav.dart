import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

/// A CalDAV (RFC 4791) client for task lists: discovery, listing, and reading and writing VTODO resources.
/// Hrefs are server paths as the server sent them, so they compare equal across requests.

final class CalDavCredentials {
  const CalDavCredentials({required this.serverUrl, required this.username, required this.password});
  final Uri serverUrl;
  final String username;
  final String password;
}

final class RemoteCalendar {
  const RemoteCalendar({required this.href, required this.displayName, this.colourHex});
  final String href;
  final String displayName;
  final String? colourHex;
}

final class RemoteTaskResource {
  const RemoteTaskResource({required this.href, required this.etag, required this.calendarData});
  final String href;
  final String etag;
  final String calendarData;
}

/// RemoteShare is one person or group a calendar is shared with.
final class RemoteShare {
  const RemoteShare({required this.shareeHref, required this.displayName, required this.canEdit});

  /// `principal:principals/users/<name>` on Nextcloud, or the same with `groups` or `circles`.
  final String shareeHref;
  final String displayName;
  final bool canEdit;

  /// Nextcloud usernames ignore case, and it may send the name back encoded or not.
  bool isWithUser(String username) {
    final lowerCaseHref = shareeHref.toLowerCase();
    final matchesEncodedName = lowerCaseHref == userShareeHref(username).toLowerCase();
    final matchesPlainName = lowerCaseHref == '$_userShareePrefix$username'.toLowerCase();
    return matchesEncodedName || matchesPlainName;
  }

  static const _userShareePrefix = 'principal:principals/users/';

  static String userShareeHref(String username) => '$_userShareePrefix${Uri.encodeComponent(username)}';
}

enum CalDavFailure { unauthorised, forbidden, changedOnServer, notFound, offline, notSupported, unexpectedResponse }

final class CalDavException implements Exception {
  const CalDavException(this.failure, this.message);
  final CalDavFailure failure;
  final String message;

  @override
  String toString() => 'CalDavException(${failure.name}): $message';
}

abstract interface class CalDavConnector {
  CalDavSession connect(CalDavCredentials credentials);
}

abstract interface class CalDavSession {
  /// The calendar home's href, found through the current user principal.
  Future<String> discoverCalendarHome();

  /// Calendars under [homeHref] that can hold tasks.
  Future<List<RemoteCalendar>> listTaskCalendars(String homeHref);

  /// Every task resource in [calendarHref], href to etag.
  Future<Map<String, String>> listTaskEtags(String calendarHref);

  Future<List<RemoteTaskResource>> fetchTasks(String calendarHref, List<String> hrefs);

  /// Writes a task and returns its new etag, when the server sends one. With [ifMatchEtag] null the resource
  /// must not exist yet. Throws [CalDavFailure.changedOnServer] when the precondition fails.
  Future<String?> putTask(String href, String calendarData, {String? ifMatchEtag});

  /// Deletes a task or a calendar. A resource that is already gone counts as deleted.
  Future<void> deleteResource(String href, {String? ifMatchEtag});

  Future<void> createTaskCalendar(String calendarHref, {required String displayName, required String colourHex});

  Future<void> updateCalendar(String calendarHref, {required String displayName, required String colourHex});

  /// Who the calendar is shared with, which is no one when it belongs to someone else. Throws
  /// [CalDavFailure.notSupported] when the server can't share calendars.
  Future<List<RemoteShare>> listShares(String calendarHref);

  /// Lets [username] read and edit the calendar. The server ignores a name it doesn't know without saying so;
  /// [listShares] tells.
  Future<void> shareCalendar(String calendarHref, {required String username});

  Future<void> stopSharingCalendar(String calendarHref, {required String shareeHref});
}

class HttpCalDavConnector implements CalDavConnector {
  HttpCalDavConnector(this._client);
  final http.Client _client;

  @override
  CalDavSession connect(CalDavCredentials credentials) => HttpCalDavSession(_client, credentials);
}

const _davNamespace = 'DAV:';
const _caldavNamespace = 'urn:ietf:params:xml:ns:caldav';
const _appleNamespace = 'http://apple.com/ns/ical/';
const _owncloudNamespace = 'http://owncloud.org/ns';
const _maximumRedirects = 5;
const _multigetBatchSize = 50;

class HttpCalDavSession implements CalDavSession {
  HttpCalDavSession(this._client, this._credentials);
  final http.Client _client;
  final CalDavCredentials _credentials;

  @override
  Future<String> discoverCalendarHome() async {
    final principalHref =
        await _findCurrentUserPrincipal(_credentials.serverUrl.path.isEmpty ? '/' : _credentials.serverUrl.path) ??
        await _findCurrentUserPrincipal('/.well-known/caldav');
    if (principalHref == null) {
      throw const CalDavException(
        CalDavFailure.unexpectedResponse,
        'The server did not say who you are. Is this a CalDAV address?',
      );
    }
    final response = await _send('PROPFIND', principalHref, depth: '0', body: _propfindBody('<c:calendar-home-set/>'));
    final homeHref = _firstResponse(response)?.prop('calendar-home-set', _caldavNamespace)?.hrefText;
    if (homeHref == null) {
      throw const CalDavException(CalDavFailure.unexpectedResponse, 'The server has no calendars for this account.');
    }
    return homeHref;
  }

  Future<String?> _findCurrentUserPrincipal(String path) async {
    try {
      final response = await _send('PROPFIND', path, depth: '0', body: _propfindBody('<d:current-user-principal/>'));
      return _firstResponse(response)?.prop('current-user-principal', _davNamespace)?.hrefText;
    } on CalDavException catch (exception) {
      final isWrongAddress =
          exception.failure == CalDavFailure.notFound || exception.failure == CalDavFailure.unexpectedResponse;
      if (isWrongAddress) return null;
      rethrow;
    }
  }

  @override
  Future<List<RemoteCalendar>> listTaskCalendars(String homeHref) async {
    final response = await _send(
      'PROPFIND',
      homeHref,
      depth: '1',
      body: _propfindBody('<d:resourcetype/><d:displayname/><a:calendar-color/><c:supported-calendar-component-set/>'),
    );
    final calendars = <RemoteCalendar>[];
    for (final entry in _parseMultistatus(response)) {
      final resourceType = entry.prop('resourcetype', _davNamespace);
      final isCalendar = resourceType?.findElements('calendar', namespaceUri: _caldavNamespace).isNotEmpty ?? false;
      if (!isCalendar) continue;
      final componentSet = entry.prop('supported-calendar-component-set', _caldavNamespace);
      final supportedComponents = componentSet
          ?.findElements('comp', namespaceUri: _caldavNamespace)
          .map((component) => component.getAttribute('name')?.toUpperCase())
          .toSet();
      // No component set means the calendar takes every component.
      final holdsTasks = supportedComponents == null || supportedComponents.contains('VTODO');
      if (!holdsTasks) continue;
      final displayName = entry.prop('displayname', _davNamespace)?.innerText.trim() ?? '';
      calendars.add(
        RemoteCalendar(
          href: entry.href,
          displayName: displayName.isEmpty ? _lastPathSegment(entry.href) : displayName,
          colourHex: entry.prop('calendar-color', _appleNamespace)?.innerText.trim(),
        ),
      );
    }
    return calendars;
  }

  @override
  Future<Map<String, String>> listTaskEtags(String calendarHref) async {
    final response = await _send(
      'REPORT',
      calendarHref,
      depth: '1',
      body:
          '<?xml version="1.0" encoding="utf-8"?>'
          '<c:calendar-query xmlns:d="DAV:" xmlns:c="$_caldavNamespace">'
          '<d:prop><d:getetag/></d:prop>'
          '<c:filter><c:comp-filter name="VCALENDAR"><c:comp-filter name="VTODO"/></c:comp-filter></c:filter>'
          '</c:calendar-query>',
    );
    return {
      for (final entry in _parseMultistatus(response))
        if (entry.prop('getetag', _davNamespace)?.innerText.trim() case final etag? when etag.isNotEmpty)
          entry.href: etag,
    };
  }

  @override
  Future<List<RemoteTaskResource>> fetchTasks(String calendarHref, List<String> hrefs) async {
    final resources = <RemoteTaskResource>[];
    for (var start = 0; start < hrefs.length; start += _multigetBatchSize) {
      final batch = hrefs.skip(start).take(_multigetBatchSize);
      final response = await _send(
        'REPORT',
        calendarHref,
        depth: '1',
        body:
            '<?xml version="1.0" encoding="utf-8"?>'
            '<c:calendar-multiget xmlns:d="DAV:" xmlns:c="$_caldavNamespace">'
            '<d:prop><d:getetag/><c:calendar-data/></d:prop>'
            '${batch.map((href) => '<d:href>${_escapeXml(href)}</d:href>').join()}'
            '</c:calendar-multiget>',
      );
      for (final entry in _parseMultistatus(response)) {
        final etag = entry.prop('getetag', _davNamespace)?.innerText.trim();
        final calendarData = entry.prop('calendar-data', _caldavNamespace)?.innerText;
        if (etag == null || calendarData == null) continue;
        resources.add(RemoteTaskResource(href: entry.href, etag: etag, calendarData: calendarData));
      }
    }
    return resources;
  }

  @override
  Future<String?> putTask(String href, String calendarData, {String? ifMatchEtag}) async {
    final response = await _send(
      'PUT',
      href,
      body: calendarData,
      contentType: 'text/calendar; charset=utf-8',
      extraHeaders: ifMatchEtag == null ? {'If-None-Match': '*'} : {'If-Match': ifMatchEtag},
    );
    return response.headers['etag'];
  }

  @override
  Future<void> deleteResource(String href, {String? ifMatchEtag}) async {
    try {
      await _send('DELETE', href, extraHeaders: {'If-Match': ?ifMatchEtag});
    } on CalDavException catch (exception) {
      if (exception.failure != CalDavFailure.notFound) rethrow;
    }
  }

  @override
  Future<void> createTaskCalendar(String calendarHref, {required String displayName, required String colourHex}) =>
      _send(
        'MKCALENDAR',
        calendarHref,
        body:
            '<?xml version="1.0" encoding="utf-8"?>'
            '<c:mkcalendar xmlns:d="DAV:" xmlns:c="$_caldavNamespace" xmlns:a="$_appleNamespace"><d:set><d:prop>'
            '<d:displayname>${_escapeXml(displayName)}</d:displayname>'
            '<a:calendar-color>${_escapeXml(colourHex)}</a:calendar-color>'
            '<c:supported-calendar-component-set><c:comp name="VTODO"/></c:supported-calendar-component-set>'
            '</d:prop></d:set></c:mkcalendar>',
      );

  @override
  Future<void> updateCalendar(String calendarHref, {required String displayName, required String colourHex}) => _send(
    'PROPPATCH',
    calendarHref,
    body:
        '<?xml version="1.0" encoding="utf-8"?>'
        '<d:propertyupdate xmlns:d="DAV:" xmlns:a="$_appleNamespace"><d:set><d:prop>'
        '<d:displayname>${_escapeXml(displayName)}</d:displayname>'
        '<a:calendar-color>${_escapeXml(colourHex)}</a:calendar-color>'
        '</d:prop></d:set></d:propertyupdate>',
  );

  @override
  Future<List<RemoteShare>> listShares(String calendarHref) async {
    final response = await _send('PROPFIND', calendarHref, depth: '0', body: _propfindBody('<o:invite/>'));
    final invite = _firstResponse(response)?.prop('invite', _owncloudNamespace);
    if (invite == null) {
      throw const CalDavException(CalDavFailure.notSupported, 'This server can\'t share lists. Nextcloud can.');
    }
    return [
      for (final user in invite.findElements('user', namespaceUri: _owncloudNamespace))
        if (user.hrefText case final shareeHref?)
          RemoteShare(
            shareeHref: shareeHref,
            displayName: _shareeDisplayName(user, shareeHref),
            canEdit: user.findAllElements('read-write', namespaceUri: _owncloudNamespace).isNotEmpty,
          ),
    ];
  }

  @override
  Future<void> shareCalendar(String calendarHref, {required String username}) => _changeShares(
    calendarHref,
    '<o:set><d:href>${_escapeXml(RemoteShare.userShareeHref(username))}</d:href><o:read-write/></o:set>',
  );

  @override
  Future<void> stopSharingCalendar(String calendarHref, {required String shareeHref}) =>
      _changeShares(calendarHref, '<o:remove><d:href>${_escapeXml(shareeHref)}</d:href></o:remove>');

  Future<void> _changeShares(String calendarHref, String changes) => _send(
    'POST',
    calendarHref,
    body:
        '<?xml version="1.0" encoding="utf-8"?>'
        '<o:share xmlns:d="DAV:" xmlns:o="$_owncloudNamespace">$changes</o:share>',
  );

  /// Sends a request and follows redirects by hand: dart:io only follows them for GET and HEAD, and
  /// `/.well-known/caldav` is nearly always a redirect.
  Future<http.Response> _send(
    String method,
    String href, {
    String? depth,
    String? body,
    String contentType = 'application/xml; charset=utf-8',
    Map<String, String> extraHeaders = const {},
  }) async {
    var url = _credentials.serverUrl.resolve(href);
    for (var redirects = 0; ; redirects++) {
      final request = http.Request(method, url)
        ..followRedirects = false
        ..headers.addAll({
          'Authorization': 'Basic ${base64.encode(utf8.encode('${_credentials.username}:${_credentials.password}'))}',
          'Depth': ?depth,
          if (body != null) 'Content-Type': contentType,
          ...extraHeaders,
        });
      if (body != null) request.bodyBytes = utf8.encode(body);

      final http.Response response;
      try {
        response = await http.Response.fromStream(await _client.send(request));
      } on http.ClientException catch (exception) {
        throw CalDavException(CalDavFailure.offline, 'Could not reach the server: ${exception.message}');
      }

      final location = response.headers['location'];
      final isRedirect = response.statusCode >= 300 && response.statusCode < 400 && location != null;
      if (isRedirect && redirects < _maximumRedirects) {
        url = url.resolve(location);
        continue;
      }
      _throwForFailedStatus(method, response);
      return response;
    }
  }

  void _throwForFailedStatus(String method, http.Response response) {
    final status = response.statusCode;
    if (status >= 200 && status < 300) return;
    throw switch (status) {
      401 => const CalDavException(CalDavFailure.unauthorised, 'The server refused the username or password.'),
      403 => const CalDavException(CalDavFailure.forbidden, 'The server refused access.'),
      404 || 410 => CalDavException(CalDavFailure.notFound, '$method ${response.request?.url.path} was not found.'),
      412 => const CalDavException(CalDavFailure.changedOnServer, 'It changed on the server first.'),
      _ => CalDavException(CalDavFailure.unexpectedResponse, '$method returned $status.'),
    };
  }
}

String _propfindBody(String props) =>
    '<?xml version="1.0" encoding="utf-8"?>'
    '<d:propfind xmlns:d="DAV:" xmlns:c="$_caldavNamespace" xmlns:a="$_appleNamespace" xmlns:o="$_owncloudNamespace">'
    '<d:prop>$props</d:prop></d:propfind>';

/// Nextcloud leaves the name out when it no longer knows the person.
String _shareeDisplayName(XmlElement user, String shareeHref) {
  final commonName = user.findElements('common-name', namespaceUri: _owncloudNamespace).firstOrNull?.innerText.trim();
  final hasCommonName = commonName != null && commonName.isNotEmpty;
  return hasCommonName ? commonName : shareeHref.split('/').last;
}

String _escapeXml(String text) =>
    text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

String _lastPathSegment(String href) =>
    Uri.decodeComponent(href.split('/').where((part) => part.isNotEmpty).lastOrNull ?? href);

/// _MultistatusEntry is one `response` from a 207 Multi-Status, with only the properties that came back 200.
final class _MultistatusEntry {
  const _MultistatusEntry(this.href, this._props);
  final String href;
  final List<XmlElement> _props;

  XmlElement? prop(String name, String namespace) {
    for (final prop in _props) {
      final element = prop.findElements(name, namespaceUri: namespace).firstOrNull;
      if (element != null) return element;
    }
    return null;
  }
}

extension on XmlElement {
  String? get hrefText => findElements('href', namespaceUri: _davNamespace).firstOrNull?.innerText.trim();
}

_MultistatusEntry? _firstResponse(http.Response response) => _parseMultistatus(response).firstOrNull;

List<_MultistatusEntry> _parseMultistatus(http.Response response) {
  final XmlDocument document;
  try {
    document = XmlDocument.parse(utf8.decode(response.bodyBytes));
  } on XmlException {
    throw const CalDavException(CalDavFailure.unexpectedResponse, 'The server sent something that is not WebDAV XML.');
  }
  return [
    for (final responseElement in document.findAllElements('response', namespaceUri: _davNamespace))
      if (responseElement.hrefText case final href?)
        _MultistatusEntry(href, [
          for (final propstat in responseElement.findElements('propstat', namespaceUri: _davNamespace))
            if (propstat.findElements('status', namespaceUri: _davNamespace).firstOrNull?.innerText.contains(' 200') ??
                false)
              ...propstat.findElements('prop', namespaceUri: _davNamespace),
        ]),
  ];
}
