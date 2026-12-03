import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Enforces the layering in CLAUDE.md: ui → app → domain, data → domain. The UI never touches data or domain
/// logic.
void main() {
  List<(String, String)> importsUnder(String directory) => [
    for (final file in Directory(
      directory,
    ).listSync(recursive: true).whereType<File>().where((file) => file.path.endsWith('.dart')))
      for (final line in file.readAsLinesSync().where((line) => line.startsWith('import '))) (file.path, line),
  ];

  test('domain is pure Dart', () {
    final badImports = importsUnder('lib/domain').where(
      (entry) =>
          entry.$2.contains('package:') ||
          entry.$2.contains('/data/') ||
          entry.$2.contains('/app/') ||
          entry.$2.contains('/ui/'),
    );
    expect(badImports, isEmpty);
  });

  test('data does not depend on app or ui', () {
    final badImports = importsUnder(
      'lib/data',
    ).where((entry) => entry.$2.contains('/app/') || entry.$2.contains('/ui/'));
    expect(badImports, isEmpty);
  });

  test('app does not depend on ui', () {
    expect(importsUnder('lib/app').where((entry) => entry.$2.contains('/ui/')), isEmpty);
  });

  test('ui uses only app and domain models', () {
    final badImports = importsUnder('lib/ui').where((entry) {
      final line = entry.$2;
      final reachesIntoStorageOrNetwork =
          line.contains('/data/') ||
          line.contains('hive') ||
          line.contains('package:http') ||
          line.contains('package:xml');
      final usesDomainLogic = line.contains('/domain/') && !line.contains('/domain/models.dart');
      final usesTheSyncEngine = line.contains('/app/sync_service.dart');
      return reachesIntoStorageOrNetwork || usesDomainLogic || usesTheSyncEngine;
    });
    expect(badImports, isEmpty);
  });
}
