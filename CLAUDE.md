# CLAUDE.md

Zhonka is a tasks app for Android in the style of iPhone Reminders, built with Flutter. Tasks live in Hive on the
phone and sync to any CalDAV server as VTODOs (Kees runs Nextcloud). The UI is built on kees-ds (`kees_ds`,
vendored in `packages/kees_ds`).

The layout follows CHUNGUS, with three changes: each controller holds one immutable state object, names are
long and descriptive, and the coverage gate is Dart, not Python.

## Ground rules

- **Ask before making architecture decisions.** This covers new packages, new layers or patterns, storage format
  changes and new external services.
- **Keep it lean.** Prefer a small hand-written solution over a dependency. Use no state-management or DI
  packages; wiring is constructor injection plus the `AppScope` InheritedWidget. The iCalendar reader and writer
  are hand-written (`domain/icalendar.dart`); WebDAV XML goes through `package:xml`.
- **Local first.** Every edit saves to Hive straight away and is marked pending. Sync runs after it and never
  blocks the UI. The app works fully with no account.
- **Never lose another client's data.** A task saved here keeps every property zhonka doesn't own (alarms,
  RRULE, X- properties), because `calendarDataForTask` patches the server's copy rather than writing a new one.

## Architecture: strict separation of concerns

```
lib/
  domain/   pure Dart: models, iCalendar, VTODO mapping, smart-list rules, sync decisions (no Flutter, no packages, no IO)
  data/     Hive repositories, codecs, the CalDAV client, the keystore
  app/      services, the sync engine and controllers: view state and user actions
  ui/       widgets only: render controller state, forward user intents
```

Allowed dependencies: `ui → app → domain` and `data → domain`. `app` composes `data`. `test/architecture_test.dart`
enforces this:

- `domain/` imports nothing outside `domain/` (only `dart:` libraries).
- `data/` never imports `app/` or `ui/`.
- `app/` never imports `ui/`.
- `ui/` imports only `app/` (not the sync engine) and `domain/models.dart`. It never imports `data/`, Hive, http,
  xml or other domain modules.

**The UI never contains business logic.** That means no filtering, sorting, date maths, validation or decisions about
what to save. A widget may lay out what a controller exposes, hold ephemeral widget state (focus, the open dialog), and
call controller methods with raw user input. Display text such as "Tomorrow, 5:00 pm" is built in
`app/formatting.dart` and handed over ready to show.

Where things go:

- **Pure rules** go in `domain/` as top-level functions or immutable value types, with time passed in.
- **Persistence** goes in `data/repositories.dart`. Each repository exposes `Listenable changes`. Boxes store plain
  maps through `data/codecs.dart`, with no adapters or codegen.
- **External systems** sit behind an interface in `data/` (`CalDavConnector`, `SecretStore`), plus a thin real
  implementation. Mark code that can't run in tests `// coverage:ignore`.
- **Use cases** go in services in `app/services.dart` (`TaskService`, `ListService`, `ListSharingService`,
  `AccountService`) and `app/sync_service.dart`.
- **Screen state** lives in one controller per screen, extending `StateController<S>` (`app/controllers/base.dart`).
  The state is **one immutable object** (`TaskListViewState`, `TaskDetailState`...). Change it by building a new copy
  and calling `emit`, never by mutating fields. `watch()` a repository and override `rebuildFromSources` to
  recompute from storage, while keeping what only the screen knows (a toggle, a draft).
- **Time** always comes from `AppServices.now()` / `today()`, never `DateTime.now()` in `app/` or `ui/`.

## Naming and comments

- Optimise for the call site: long, descriptive names (`requestSyncSoon`, `taskIdsDeletedOnServer`), no `_s`/`_c`.
- Name intermediate booleans before branching on them (`final isMovingFromAnotherList = ...`).
- Comment sparsely: a decision that isn't obvious, or a trap. Symbol comments start with the symbol name.

## Sync

- **Order:** push list changes, pull lists, then for each list push tasks, pull tasks, push again. The second push
  sends local edits that won a conflict during the pull.
- **Pull:** a `calendar-query` REPORT lists every VTODO's etag; `planPull` (domain) decides what to fetch, what was
  deleted elsewhere and what to recreate; `calendar-multiget` fetches the changed ones.
- **Conflicts:** when both sides changed a task, the later `LAST-MODIFIED` wins whole (`resolveFetchedTask`).
  A task deleted elsewhere but edited here goes back up. A delete here always wins.
- **Writes** use `If-None-Match: *` to create and `If-Match: <etag>` to update. A 412 is left for the pull to sort
  out. An edit made while a write is in flight stays pending (`_recordWrittenTask`).
- **Moving lists** is a PUT into the new calendar and a DELETE from the old one. Subtasks move with their parent.
- **Flag:** iCalendar has no flag, so it is stored as `X-ZHONKA-FLAGGED:TRUE`. Servers keep X- properties.
- **Times:** zhonka writes UTC. A `TZID` time from another client is read as phone-local wall time, since Dart has
  no time zone database.
- **Sharing** uses Nextcloud's `oc:share` POST, not a CalDAV standard, and only works online. Nextcloud answers 200 even
  for a username it doesn't know, so `ListSharingService` reads the shares back to check.
- **Triggers:** on launch, on resume, pull to refresh, and `requestSyncSoon` one second after any edit.

## UI: kees-ds

- Read `packages/kees_ds/README.md`, and follow the hero-ds consumer rules: components first (`HButton`, `HCard`,
  `HListRow`, `HTextField`, `showHDialog`...), tokens only (`HeroColors`, `HeroSpacing`, `HeroType`; no hex, no bare
  sizes), Phosphor icons (regular, fill only for "on"), sentence case, NZ English.
- Lists and smart lists are categories, so they take crayons (`ListColour.crayon`). `ListColour` names match the
  crayons, and its hex values match the crayon fills, so other clients show the same colour.
- `lib/ui/theme.dart` holds only what kees-ds leaves to the app: `Gap`, `onCrayonFill` and the Material theme for the
  app bar, date and time pickers and refresh indicator.
- `packages/kees_ds` is vendored from kees-ds; `VENDORED.md` says which release. Don't edit it here: change kees-ds,
  release it, then run `tool/vendor_kees_ds.sh <tag>`.

## Testing: everything is tested

Every change ships with tests. Coverage minimums are domain 95%, data 90%, app 90% and ui 85%, enforced by
`tool/check_coverage.dart`. The suite currently sits at about 99%.

```
flutter test                                          # all tests
flutter test --coverage && dart run tool/check_coverage.dart
flutter test --update-goldens                         # after an intended visual change; review every PNG
```

- **`domain/`:** plain unit tests with edge cases.
- **`data/`:** a real Hive store in a temp dir through `TestEnv`; the CalDAV client against `MockClient` with
  Nextcloud-shaped multistatus responses.
- **`app/`:** services, sync and controllers against `TestEnv`: temp Hive, a settable clock (`testNow` =
  Thu 3 Dec 2026, 09:00) and `FakeCalDavServer`, an in-memory server with real precondition rules.
- **`ui/`:** widget tests for every screen's main flows, plus goldens for key screens, generated on Linux.
- After any action that writes to Hive in a widget test, call `settleIO(tester)`, not a bare `pumpAndSettle()`.

## Workflow

- Run `dart format` (page width 120), `flutter analyze` (must be clean) and `flutter test` before committing.
- CI (`.github/workflows/ci.yml`) runs the same checks plus the coverage minimums and kees_ds's own suite. It uses the
  Flutter in `.flutter-version`, the one the goldens were made with. Changing Flutter means regenerating goldens in
  the same commit.

## Releases

release-please (`.github/workflows/release.yml`) keeps a release PR open from the Conventional Commits on main.
Merging it tags the version and attaches an APK signed with the key in `op://homelab/zhonka-release`, which homelab's
tofu sets as the `ZHONKA_KEYSTORE_*` secrets. Install that APK on the phone.

Local release builds are signed with the debug key, so Android won't install one over a release build. Sideload a
local build only after uninstalling; nothing is lost, because the tasks are on the server.
