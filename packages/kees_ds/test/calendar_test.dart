import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';

final _today = DateTime(2026, 10, 14);
final _now = DateTime(2026, 10, 14, 11, 5);

HCalendarEvent _e(
  String id,
  String title,
  DateTime day,
  int h,
  int m,
  int minutes, {
  HCalendarEventStatus status = HCalendarEventStatus.planned,
  bool allDay = false,
  bool movable = true,
}) {
  final start = DateTime(day.year, day.month, day.day, h, m);
  return HCalendarEvent(
    id: id,
    title: title,
    start: start,
    end: start.add(Duration(minutes: minutes)),
    allDay: allDay,
    detail: 'Sarah',
    status: status,
    movable: movable,
  );
}

Widget _app(Widget child, {Size size = const Size(1000, 800)}) => MediaQuery(
  data: MediaQueryData(size: size),
  child: MaterialApp(
    home: Scaffold(
      body: SizedBox(width: size.width, height: size.height, child: child),
    ),
  ),
);

void main() {
  testWidgets('week shows each event once and opens it on tap', (tester) async {
    HCalendarEvent? opened;
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(
      _app(
        HCalendar(
          view: HCalendarView.week,
          date: _today,
          today: _today,
          now: _now,
          events: [_e('a', 'Phonics B', _today, 9, 30, 40, status: HCalendarEventStatus.done)],
          onEventTap: (e) => opened = e,
        ),
      ),
    );
    expect(find.text('Phonics B'), findsOneWidget);
    await tester.tap(find.text('Phonics B'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(opened?.id, 'a');
    expect(find.bySemanticsLabel(RegExp('Phonics B, 9:30 to 10:10, Sarah, done')), findsOneWidget);
  });

  testWidgets('Confirm confirms without opening the event', (tester) async {
    HCalendarEvent? opened;
    HCalendarEvent? confirmed;
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(
      _app(
        HCalendar(
          view: HCalendarView.week,
          date: _today,
          today: _today,
          now: _now,
          events: [_e('t', 'Theo social', _today, 14, 0, 30, status: HCalendarEventStatus.unconfirmed)],
          onEventTap: (e) => opened = e,
          onConfirm: (e) => confirmed = e,
        ),
      ),
    );
    await tester.tap(find.text('Confirm'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(confirmed?.id, 't');
    expect(opened, isNull);
  });

  testWidgets('overlapping events share the column side by side', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(
      _app(
        HCalendar(
          view: HCalendarView.day,
          date: _today,
          today: _today,
          now: _now,
          events: [_e('a', 'First', _today, 10, 0, 60), _e('b', 'Second', _today, 10, 30, 60)],
        ),
      ),
    );
    final a = tester.getRect(find.text('First'));
    final b = tester.getRect(find.text('Second'));
    expect(b.left, greaterThan(a.right));
  });

  testWidgets('wide month shows three chips, then "+N more"', (tester) async {
    DateTime? opened;
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(
      _app(
        HCalendar(
          view: HCalendarView.month,
          date: _today,
          today: _today,
          now: _now,
          events: [for (var i = 0; i < 5; i++) _e('$i', 'Session $i', DateTime(2026, 10, 7), 9 + i, 0, 30)],
          onDateChanged: (d) => opened = d,
        ),
      ),
    );
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('+2 more'), findsOneWidget);
    await tester.tap(find.text('+2 more'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(opened, DateTime(2026, 10, 7));
  });

  testWidgets('compact month chooses a day and lists it below', (tester) async {
    var date = _today;
    await tester.binding.setSurfaceSize(const Size(390, 900));
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _app(
          SingleChildScrollView(
            child: HCalendar(
              view: HCalendarView.month,
              date: date,
              today: _today,
              now: _now,
              events: [_e('r', 'Reading 1:1', DateTime(2026, 10, 15), 9, 0, 30)],
              labels: HCalendarLabels(events: (n) => '$n sessions'),
              onDateChanged: (d) => setState(() => date = d),
            ),
          ),
          size: const Size(390, 900),
        ),
      ),
    );
    expect(find.text('Wednesday 14 October'), findsOneWidget);
    expect(find.text('Reading 1:1'), findsNothing);
    await tester.tap(find.text('15'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Thursday 15 October'), findsOneWidget);
    expect(find.text('1 sessions'), findsOneWidget);
    expect(find.text('Reading 1:1'), findsOneWidget);
  });

  testWidgets('a closed week folds to one row on compact', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    await tester.pumpWidget(
      _app(
        SingleChildScrollView(
          child: HCalendar(
            view: HCalendarView.month,
            date: _today,
            today: _today,
            now: _now,
            events: const [],
            notes: {for (var d = 26; d <= 30; d++) DateTime(2026, 10, d): 'Half term'},
          ),
        ),
        size: const Size(390, 900),
      ),
    );
    expect(find.text('26 to 30'), findsOneWidget);
    expect(find.text('Half term'), findsOneWidget);
  });

  testWidgets('compact week shows the strip and the chosen day only', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    await tester.pumpWidget(
      _app(
        SingleChildScrollView(
          child: HCalendar(
            view: HCalendarView.week,
            date: _today,
            today: _today,
            now: _now,
            events: [_e('a', 'Today one', _today, 9, 0, 30), _e('b', 'Tomorrow one', DateTime(2026, 10, 15), 9, 0, 30)],
          ),
        ),
        size: const Size(390, 900),
      ),
    );
    expect(find.text('Today one'), findsOneWidget);
    expect(find.text('Tomorrow one'), findsNothing);
    for (final day in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri']) {
      expect(find.text(day), findsOneWidget);
    }
  });

  Widget week({
    required List<HCalendarEvent> events,
    ValueChanged<DateTime>? onCreate,
    void Function(HCalendarEvent, DateTime)? onMoved,
    HCalendarView view = HCalendarView.week,
  }) => _app(
    HCalendar(
      view: view,
      date: _today,
      today: _today,
      now: _now,
      events: events,
      onCreate: onCreate,
      onEventMoved: onMoved,
    ),
  );

  testWidgets('tapping empty grid adds at the quarter hour under it', (tester) async {
    DateTime? created;
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(week(events: [_e('a', 'Phonics B', _today, 9, 30, 40)], onCreate: (d) => created = d));
    // Two hours (2 x 84) below Phonics B, in Wednesday's column.
    final block = tester.getCenter(find.text('Phonics B'));
    await tester.tapAt(block + const Offset(0, 168));
    await tester.pump(const Duration(milliseconds: 300));
    expect(created, isNotNull);
    expect(created!.day, 14);
    expect(created!.minute % 15, 0);
    expect(created!.hour, 11);
  });

  testWidgets('a mouse drags an event an hour later and across a day', (tester) async {
    HCalendarEvent? moved;
    DateTime? to;
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(
      week(
        events: [_e('a', 'Phonics B', _today, 9, 30, 40)],
        onMoved: (e, d) {
          moved = e;
          to = d;
        },
      ),
    );
    final columns = (1000 - 2 - 56) / 5;
    await tester.drag(find.text('Phonics B'), Offset(columns, 84), kind: PointerDeviceKind.mouse);
    await tester.pump();
    expect(moved?.id, 'a');
    expect(to, DateTime(2026, 10, 15, 10, 30));
  });

  testWidgets('on touch a swipe does not move an event; a long press then drag does', (tester) async {
    DateTime? to;
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(week(events: [_e('a', 'Phonics B', _today, 9, 30, 40)], onMoved: (_, d) => to = d));
    await tester.drag(find.text('Phonics B'), const Offset(0, 84));
    await tester.pump();
    expect(to, isNull);

    final g = await tester.startGesture(tester.getCenter(find.text('Phonics B')));
    await tester.pump(const Duration(milliseconds: 600));
    await g.moveBy(const Offset(0, 42));
    await tester.pump();
    await g.moveBy(const Offset(0, 42));
    await tester.pump();
    await g.up();
    await tester.pump();
    expect(to, DateTime(2026, 10, 14, 10, 30));
  });

  testWidgets('Escape cancels a drag, and an event that cannot move stays put', (tester) async {
    DateTime? to;
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(
      week(
        events: [_e('a', 'Phonics B', _today, 9, 30, 40), _e('b', 'Ran already', _today, 11, 0, 30, movable: false)],
        onMoved: (_, d) => to = d,
      ),
    );
    final g = await tester.startGesture(tester.getCenter(find.text('Phonics B')), kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(0, 40));
    await tester.pump();
    await g.moveBy(const Offset(0, 44));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await g.up();
    await tester.pump();
    expect(to, isNull);

    await tester.drag(find.text('Ran already'), const Offset(0, 84), kind: PointerDeviceKind.mouse);
    await tester.pump();
    expect(to, isNull);
  });

  testWidgets('a month chip dragged to another day keeps its time', (tester) async {
    DateTime? to;
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(
      week(
        view: HCalendarView.month,
        events: [_e('a', 'Phonics B', DateTime(2026, 10, 7), 9, 30, 40)],
        onMoved: (_, d) => to = d,
      ),
    );
    final cell = (1000 - 2 - 4) / 5;
    await tester.drag(find.text('9:30 Phonics B'), Offset(cell, 0), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(to, DateTime(2026, 10, 8, 9, 30));
  });

  testWidgets('colour by status: ran is green, someone absent orange, not run red, still to come neutral', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    Color fill(String title) {
      final box = find.ancestor(of: find.text(title), matching: find.byType(Container)).evaluate().map((e) {
        final d = (e.widget as Container).decoration;
        return d is BoxDecoration ? d.color : null;
      });
      return box.whereType<Color>().first;
    }

    await tester.pumpWidget(
      _app(
        HCalendar(
          view: HCalendarView.week,
          date: _today,
          today: _today,
          now: _now,
          colourBy: HCalendarColourBy.status,
          events: [
            _e('a', 'Ran', DateTime(2026, 10, 12), 9, 30, 30, status: HCalendarEventStatus.done),
            _e('b', 'Some away', DateTime(2026, 10, 13), 9, 30, 30, status: HCalendarEventStatus.partial),
            _e('c', 'Not run', _today, 9, 30, 30, status: HCalendarEventStatus.missed),
            _e('d', 'Coming', DateTime(2026, 10, 15), 9, 30, 30),
          ],
        ),
      ),
    );
    expect(fill('Ran'), HeroColors.tick100);
    expect(fill('Some away'), HeroColors.cone100);
    expect(fill('Not run'), HeroColors.redpen50);
    expect(fill('Coming'), HeroColors.chalk100);
    expect(find.bySemanticsLabel(RegExp('Some away.*partly')), findsOneWidget);
  });

  testWidgets('an unassigned session sits above All day and is dragged onto the grid to get its time', (tester) async {
    HCalendarEvent? moved;
    DateTime? to;
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    final noTime = HCalendarEvent(
      id: 'u',
      title: 'Phonics from a note',
      start: DateTime(2026, 10, 13),
      end: DateTime(2026, 10, 13, 0, 30),
      unassigned: true,
      status: HCalendarEventStatus.done,
      movable: false,
    );
    await tester.pumpWidget(
      week(
        events: [
          noTime,
          _e('d', '1:1 day support', DateTime(2026, 10, 15), 9, 0, 360, allDay: true),
          _e('a', 'Phonics B', _today, 9, 30, 40),
        ],
        onMoved: (e, d) {
          moved = e;
          to = d;
        },
      ),
    );
    expect(find.text('Unassigned'), findsOneWidget);
    expect(find.text('All day'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Unassigned')).dy, lessThan(tester.getTopLeft(find.text('All day')).dy));

    // Down from Tuesday's lane to 10:00 (an hour below the 9:00 line).
    final pill = tester.getCenter(find.text('Phonics from a note'));
    final nine = tester.getCenter(find.text('9:00'));
    final g = await tester.startGesture(pill, kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(0, 20));
    await tester.pump();
    await g.moveTo(Offset(pill.dx, nine.dy + 84 + 2));
    await tester.pump();
    await g.up();
    await tester.pump();
    expect(moved?.id, 'u');
    expect(to, DateTime(2026, 10, 13, 10, 0));
  });

  test('week labels run across a month', () {
    expect(hCalendarWeekLabel(DateTime(2026, 10, 14)), '12 to 16 Oct');
    expect(hCalendarWeekLabel(DateTime(2026, 10, 1)), '28 Sep to 2 Oct');
    expect(hCalendarLongDate(DateTime(2026, 10, 14)), 'Wednesday 14 October');
  });
}
