# zhonka

A tasks app for Android in the style of iPhone Reminders, built with Flutter, that syncs over CalDAV.

- **Smart lists:** Today (including overdue), Scheduled (grouped by day), All, Flagged and Completed.
- **Your lists:** coloured lists, each one a CalDAV calendar. Create, rename, recolour and delete them here or in
  any other client.
- **Sharing:** share a list with someone else on your Nextcloud, see who has it and stop sharing it.
- **Tasks:** title, notes, due date with an optional time, priority, flag, and subtasks one level deep. Tick a task
  off with its circle; it stays in view until you leave the list, so a mis-tap is easy to undo.
- **Quick add:** type at the bottom of a list and press enter. On Today a new task is due today; on Flagged it is
  flagged.
- **CalDAV sync:** Nextcloud, Fastmail, Radicale and other CalDAV servers. It works offline and syncs on launch, on
  resume, on pull to refresh and a second after each edit. Alarms, repeats and anything else another client wrote
  are kept.

## Structure

```
lib/
  domain/   pure Dart: models, iCalendar reader/writer, VTODO mapping, smart-list rules, sync decisions
  data/     Hive repositories + codecs, CalDAV client, keystore
  app/      AppServices (composition root), sync engine, services, one controller per screen
  ui/       widgets only, built on kees-ds (vendored in packages/kees_ds)
```

See [CLAUDE.md](CLAUDE.md) for the layering rules (enforced by `test/architecture_test.dart`), the sync design and
the testing conventions.

## Develop

```
flutter pub get
flutter test                                          # unit, widget and golden tests
flutter test --coverage && dart run tool/check_coverage.dart
flutter run                                           # Android device or emulator
```

To use Nextcloud, sign in with `https://your.server/remote.php/dav` and an app password (Settings > Security >
Devices & sessions).
