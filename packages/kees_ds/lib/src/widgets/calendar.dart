import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart' show HardwareKeyboard, KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'crayon.dart';
import 'press.dart';
import 'tag.dart';

/// Which span the calendar shows (calendar.md).
enum HCalendarView { day, week, month }

/// Wide or compact; `auto` picks by the calendar's own width (compact under 768).
enum HCalendarLayout { auto, wide, compact }

/// What happened to an event (calendar.md, "Event"). Never colour alone: done and missed carry an icon,
/// unconfirmed a word.
enum HCalendarEventStatus { planned, done, partial, missed, unconfirmed }

/// What colours an event: its category hue, or what happened (calendar.md, "Colour by status").
enum HCalendarColourBy { hue, status }

/// One thing on the calendar.
class HCalendarEvent {
  final String id;
  final String title;
  final DateTime start;
  final DateTime end;
  final bool allDay;

  /// One line: who and when ("9:30 · Sarah"), or why it did not run.
  final String? detail;

  /// The category (the intervention), never a meaning.
  final HCrayon hue;
  final HCalendarEventStatus status;

  /// False keeps it where it is: it does not lift when dragged (calendar.md, "Moving").
  final bool movable;

  /// It happened on its day but nobody recorded when: it sits in the Unassigned lane until it is dragged onto
  /// the grid (calendar.md, "Unassigned").
  final bool unassigned;

  const HCalendarEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.allDay = false,
    this.detail,
    this.hue = HCrayon.teal,
    this.status = HCalendarEventStatus.planned,
    this.movable = true,
    this.unassigned = false,
  });

  Duration get duration => end.difference(start);
}

/// The words the calendar draws, so an app can say "Ran" for done.
class HCalendarLabels {
  final String done;
  final String partial;
  final String missed;
  final String unassigned;
  final String noTime;
  final String confirm;
  final String allDay;
  final String today;
  final String Function(int count) more;
  final String Function(int count) events;

  /// An event's time, on chips, the agenda and labels. Default 24-hour, "9:30", "13:15".
  final String Function(DateTime time) time;

  /// The wide gutter's hour ("9:00").
  final String Function(int hour) hour;

  /// The compact gutter's hour ("9am").
  final String Function(int hour) compactHour;

  const HCalendarLabels({
    this.done = 'Done',
    this.partial = 'Partly',
    this.missed = 'Missed',
    this.unassigned = 'Unassigned',
    this.noTime = 'No time',
    this.confirm = 'Confirm',
    this.allDay = 'All day',
    this.today = 'Today',
    this.more = _more,
    this.events = _events,
    this.time = hCalendarTime,
    this.hour = _hour,
    this.compactHour = _compactHour,
  });

  static String _more(int n) => '+$n more';
  static String _events(int n) => n == 1 ? '1 event' : '$n events';
  static String _hour(int h) => '$h:00';
  static String _compactHour(int h) => h == 12 ? '12pm' : (h < 12 ? '${h}am' : '${h - 12}pm');

  String status(HCalendarEventStatus s) => switch (s) {
    HCalendarEventStatus.done => done,
    HCalendarEventStatus.partial => partial,
    HCalendarEventStatus.missed => missed,
    HCalendarEventStatus.unconfirmed => confirm,
    HCalendarEventStatus.planned => '',
  };
}

/// "9:30", "13:15".
String hCalendarTime(DateTime t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _weekdaysShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _weekdaysLong = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
DateTime _monday(DateTime d) => _day(d).subtract(Duration(days: d.weekday - DateTime.monday));
DateTime _add(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

/// "Wednesday 14 October".
String hCalendarLongDate(DateTime d) => '${_weekdaysLong[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';

/// "October 2026".
String hCalendarMonthLabel(DateTime d) => '${_months[d.month - 1]} ${d.year}';

/// "12 to 16 Oct", or "29 Sep to 3 Oct" across a month. [weekends] runs it to Sunday.
String hCalendarWeekLabel(DateTime d, {bool weekends = false}) {
  final start = _monday(d);
  final end = _add(start, weekends ? 6 : 4);
  String short(DateTime x) => _months[x.month - 1].substring(0, 3);
  return start.month == end.month
      ? '${start.day} to ${end.day} ${short(end)}'
      : '${start.day} ${short(start)} to ${end.day} ${short(end)}';
}

/// Off the scale, kept from the boards (calendar.md, "Tokens").
abstract final class _K {
  static const hourWide = 84.0;
  static const hourCompact = 52.0;
  static const gutterWide = 72.0;
  static const gutterCompact = 44.0;
  static const gridInsetCompact = 8.0;
  static const minBlock = 40.0;
  static const headerWide = 44.0;
  static const allDayLane = 34.0;
  static const chip = 22.0;
  static const hueBar = 3.0;
  static const agendaBar = 4.0;
  static const todayCircleWide = 28.0;
  static const todayCircleMonth = 22.0;
  static const dot = 6.0;
  static const monthRow = 133.0;
  static const compactRow = 56.0;
  static const sideMonth = 320.0;
  static const tight = 16 / 12; // 12 on 16 leading
  static const confirmInline = 150.0;
  static const snapMinutes = 15;
  static const ghostMin = 20.0;
  static const addButton = 24.0;
  static const sideMonthFrom = 900.0;
}

TextStyle get _eventTitle => HeroType.titleXs.copyWith(height: _K.tight, letterSpacing: 0);
TextStyle get _eventDetail => HeroType.textXs.copyWith(height: _K.tight, letterSpacing: 0);

// ---------------------------------------------------------------------------
// HCalendar
// ---------------------------------------------------------------------------

/// A day, week or month of events (calendar.md). Wide or compact by its own width.
class HCalendar extends StatelessWidget {
  final HCalendarView view;

  /// Any day in the range on show; the chosen day on compact.
  final DateTime date;
  final List<HCalendarEvent> events;

  /// A day chosen on compact, or a day opened from the wide month or week.
  final ValueChanged<DateTime>? onDateChanged;
  final ValueChanged<HCalendarEvent>? onEventTap;
  final ValueChanged<HCalendarEvent>? onConfirm;

  /// Tapping empty space: a start from the grid (to the quarter hour), or a day at midnight from the month's add
  /// button (calendar.md, "Adding"). Null shows no add affordances.
  final ValueChanged<DateTime>? onCreate;

  /// An event dropped somewhere new (calendar.md, "Moving"). The calendar draws it where it was until [events]
  /// changes. Null: nothing lifts.
  final void Function(HCalendarEvent event, DateTime newStart)? onEventMoved;

  /// Colour by category (default) or by what happened.
  final HCalendarColourBy colourBy;

  /// Closed days and their reason ("Half term"), by day.
  final Map<DateTime, String> notes;
  final bool weekends;
  final Duration dayStart;
  final Duration dayEnd;

  /// Pinned by tests and stories; default now.
  final DateTime? today;
  final DateTime? now;
  final HCalendarLabels labels;
  final HCalendarLayout layout;

  const HCalendar({
    super.key,
    required this.view,
    required this.date,
    required this.events,
    this.onDateChanged,
    this.onEventTap,
    this.onConfirm,
    this.onCreate,
    this.onEventMoved,
    this.colourBy = HCalendarColourBy.hue,
    this.notes = const {},
    this.weekends = false,
    this.dayStart = const Duration(hours: 8, minutes: 30),
    this.dayEnd = const Duration(hours: 15, minutes: 30),
    this.today,
    this.now,
    this.labels = const HCalendarLabels(),
    this.layout = HCalendarLayout.auto,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final hero = HeroTheme.of(context);
        final compact = switch (layout) {
          HCalendarLayout.compact => true,
          HCalendarLayout.wide => false,
          HCalendarLayout.auto => constraints.maxWidth < HeroBreakpoint.bMd,
        };
        final c = _Ctx(this, bounded: constraints.hasBoundedHeight, hero: hero);
        if (compact) {
          return switch (view) {
            HCalendarView.month => _CompactMonthWithAgenda(c: c),
            HCalendarView.week || HCalendarView.day => _CompactDay(c: c),
          };
        }
        return switch (view) {
          HCalendarView.month => _WideMonth(c: c),
          HCalendarView.week => _TimeGrid(c: c, days: c.weekDays(date), compact: false),
          HCalendarView.day => _WideDay(c: c),
        };
      },
    );
  }
}

/// What every part reads: the props plus helpers.
class _Ctx {
  final HCalendar w;
  final bool bounded;

  /// The mode's palette, read once in [HCalendar.build].
  final HeroPalette hero;
  _Ctx(this.w, {required this.bounded, required this.hero});

  DateTime get today => _day(w.today ?? DateTime.now());
  DateTime get date => _day(w.date);
  HCalendarLabels get labels => w.labels;
  int get dayCount => w.weekends ? 7 : 5;

  List<DateTime> weekDays(DateTime d) => [for (var i = 0; i < dayCount; i++) _add(_monday(d), i)];

  String? noteOn(DateTime d) {
    for (final e in w.notes.entries) {
      if (_same(e.key, d)) return e.value;
    }
    return null;
  }

  /// A day's events: unassigned first, then all day, then by time. [allDay] true: all-day only; false: timed
  /// only (on the grid). [unassigned] true: the Unassigned lane only.
  List<HCalendarEvent> on(DateTime d, {bool? allDay, bool unassigned = false}) => [
    for (final e in w.events)
      if (_same(e.start, d) && (unassigned ? e.unassigned : allDay == null || (!e.unassigned && e.allDay == allDay))) e,
  ]..sort((a, b) => _rank(a) != _rank(b) ? _rank(a) - _rank(b) : a.start.compareTo(b.start));

  static int _rank(HCalendarEvent e) => e.unassigned ? 0 : (e.allDay ? 1 : 2);

  /// Unassigned events move whatever their status: placing one records what already happened.
  bool canMove(HCalendarEvent e) => w.onEventMoved != null && !e.allDay && (e.unassigned || e.movable);

  bool get byStatus => w.colourBy == HCalendarColourBy.status;

  String semantics(HCalendarEvent e) => [
    e.title,
    if (e.unassigned)
      labels.noTime
    else if (e.allDay)
      labels.allDay
    else
      '${labels.time(e.start)} to ${labels.time(e.end)}',
    if ((e.detail ?? '').isNotEmpty) e.detail!,
    if (labels.status(e.status) case final s when s.isNotEmpty) s.toLowerCase(),
  ].join(', ');
}

// ---------------------------------------------------------------------------
// Event pieces
// ---------------------------------------------------------------------------

typedef _Tone = ({Color bg, Color fg, Color? border, bool dashed, Color bar});

/// Every event's colours, by hue or by status (calendar.md, "Event" and "Colour by status").
_Tone _tone(_Ctx c, HCalendarEvent e) {
  final hero = c.hero;
  if (e.status == HCalendarEventStatus.unconfirmed) {
    return (
      bg: hero.bg,
      fg: hero.moss700,
      border: hero.moss400,
      dashed: true,
      bar: hero.moss400,
    );
  }
  if (c.byStatus) {
    return switch (e.status) {
      HCalendarEventStatus.done => (
        bg: hero.tick100,
        fg: hero.tick800,
        border: null,
        dashed: false,
        bar: hero.tick500,
      ),
      HCalendarEventStatus.partial => (
        bg: hero.cone100,
        fg: hero.cone800,
        border: null,
        dashed: false,
        bar: hero.cone500,
      ),
      HCalendarEventStatus.missed => (
        bg: hero.redpen50,
        fg: hero.dangerText,
        border: hero.dangerBorder,
        dashed: false,
        bar: hero.redpen600,
      ),
      _ => (bg: hero.surfaceHover, fg: hero.text, border: null, dashed: false, bar: hero.borderHover),
    };
  }
  final b = _blockColours(hero, e);
  return (bg: b.bg, fg: b.fg, border: b.border, dashed: b.dashed, bar: e.hue.of(hero).c500);
}

({Color bg, Color fg, Color? border, bool dashed}) _blockColours(HeroPalette hero, HCalendarEvent e) => switch (e.status) {
  HCalendarEventStatus.missed => (
    bg: hero.dangerBg,
    fg: hero.dangerText,
    border: hero.dangerBorder,
    dashed: false,
  ),
  HCalendarEventStatus.unconfirmed => (
    bg: hero.bg,
    fg: hero.moss700,
    border: hero.moss400,
    dashed: true,
  ),
  _ => (bg: e.hue.of(hero).c100, fg: e.hue.of(hero).c700, border: null, dashed: false),
};

Widget? _statusIcon(HeroPalette hero, HCalendarEventStatus s) => switch (s) {
  HCalendarEventStatus.done => Icon(PhosphorIconsRegular.check, size: 12, color: hero.successIcon),
  HCalendarEventStatus.partial => Icon(PhosphorIconsRegular.userMinus, size: 12, color: hero.warningIcon),
  HCalendarEventStatus.missed => Icon(PhosphorIconsRegular.x, size: 12, color: hero.dangerIcon),
  _ => null,
};

/// "Confirm": confirms in place, never opens the event.
class _ConfirmLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final double height;
  const _ConfirmLink({required this.label, this.onTap, this.height = _K.tight});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return HPressable(
      onTap: onTap,
      semanticLabel: label,
      builder: (context, s) => Text(
        label,
        style: HeroType.titleXs.copyWith(
          height: height,
          letterSpacing: 0,
          color: s.hovered ? hero.textLinkHover : hero.textLink,
        ),
      ),
    );
  }
}

/// A 1.5 dashed rounded border (unconfirmed events). Flutter has no dashed [Border].
class _Dashed extends StatelessWidget {
  final double radius;
  /// Defaults to `moss400` (its mirror in dark).
  final Color? colour;
  final double width;
  final Widget child;
  const _Dashed({required this.radius, required this.child, this.colour, this.width = 1.5});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(foregroundPainter: _DashedPainter(radius, colour ?? HeroTheme.of(context).moss400, width), child: child);
}

class _DashedPainter extends CustomPainter {
  final double radius;
  final Color colour;
  final double stroke;
  _DashedPainter(this.radius, this.colour, [this.stroke = 1.5]);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(stroke / 2),
      Radius.circular(radius - stroke / 2),
    );
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final path = Path()..addRRect(rect);
    for (final PathMetric m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, math.min(d + 4, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) => old.radius != radius || old.colour != colour || old.stroke != stroke;
}

/// An event on the time grid (calendar.md, "Event block").
class _Block extends StatelessWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  final HCalendarEvent e;
  final double height;
  const _Block({required this.c, required this.e, required this.height});

  @override
  Widget build(BuildContext context) {
    final k = _tone(c, e);
    final unconfirmed = e.status == HCalendarEventStatus.unconfirmed;
    final icon = _statusIcon(hero, e.status);
    final twoLines = height >= _K.minBlock - 2;
    return LayoutBuilder(
      builder: (context, box) {
        // A narrow block (a shared lane) keeps its title whole: "Confirm" moves to the second line.
        final confirmBelow = unconfirmed && box.maxWidth < _K.confirmInline;
        return _body(context, k, unconfirmed, icon, twoLines, confirmBelow);
      },
    );
  }

  Widget _body(BuildContext context, _Tone k, bool unconfirmed, Widget? icon, bool twoLines, bool confirmBelow) {
    final confirm = _ConfirmLink(
      label: c.labels.confirm,
      onTap: c.w.onConfirm == null ? null : () => c.w.onConfirm!(e),
    );
    final body = Container(
      height: height,
      padding: EdgeInsets.symmetric(horizontal: HeroSpacing.s2, vertical: unconfirmed ? 3 : HeroSpacing.s1),
      decoration: BoxDecoration(color: k.bg, borderRadius: BorderRadius.circular(HeroRadius.rLg)),
      // The edge is painted over the block, as the board's inset ring is, so it takes no room from two lines of
      // text in a half-hour block.
      foregroundDecoration: k.border != null && !k.dashed
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(HeroRadius.rLg),
              border: Border.all(color: k.border!),
            )
          : null,
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  e.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _eventTitle.copyWith(color: k.fg),
                ),
              ),
              if (unconfirmed && !confirmBelow) ...[
                const SizedBox(width: 6),
                confirm,
              ] else if (icon != null) ...[
                const SizedBox(width: HeroSpacing.s1),
                icon,
              ],
            ],
          ),
          if (twoLines && confirmBelow)
            Align(alignment: Alignment.centerLeft, child: confirm)
          else if (twoLines && (e.detail?.isNotEmpty ?? false))
            Text(
              e.detail!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _eventDetail.copyWith(color: k.fg),
            ),
        ],
      ),
    );
    return HPressable(
      onTap: c.w.onEventTap == null ? null : () => c.w.onEventTap!(e),
      semanticLabel: c.semantics(e),
      builder: (context, s) => k.dashed ? _Dashed(radius: HeroRadius.rLg, child: body) : body,
    );
  }
}

/// An all-day or unassigned event as a 24 pill (the lanes above the grid). Unassigned pills are dashed with a
/// grip: they are waiting to be dragged to when they happened (calendar.md, "Unassigned").
class _AllDayPill extends StatelessWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  final HCalendarEvent e;
  const _AllDayPill({required this.c, required this.e});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final k = _tone(c, e);
    final body = Container(
      height: HeroSpacing.s6,
      padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s2),
      decoration: BoxDecoration(
        color: e.unassigned ? hero.surface : k.bg,
        borderRadius: BorderRadius.circular(HeroRadius.rMd),
      ),
      child: Row(
        children: [
          if (e.unassigned) ...[
            Icon(PhosphorIconsRegular.dotsSixVertical, size: 12, color: hero.textSubtle),
            const SizedBox(width: HeroSpacing.s1),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: k.bar, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              e.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _eventTitle.copyWith(color: e.unassigned ? hero.text : k.fg),
            ),
          ),
          if (_statusIcon(hero, e.status) case final icon?) ...[const SizedBox(width: HeroSpacing.s1), icon],
        ],
      ),
    );
    return HPressable(
      onTap: c.w.onEventTap == null ? null : () => c.w.onEventTap!(e),
      semanticLabel: c.semantics(e),
      builder: (context, s) =>
          e.unassigned ? _Dashed(radius: HeroRadius.rMd, colour: hero.borderStrong, width: 1, child: body) : body,
    );
  }
}

/// A 22 tall event in a wide month cell (calendar.md, "Chip").
class _Chip extends StatelessWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  final HCalendarEvent e;
  final bool inMonth;
  final bool onSelected;
  const _Chip({required this.c, required this.e, required this.inMonth, this.onSelected = false});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final label = e.unassigned
        ? '${c.labels.noTime} · ${e.title}'
        : e.allDay
        ? e.title
        : '${c.labels.time(e.start)} ${e.title}';
    final textStyle = HeroType.textXs.copyWith(fontWeight: FontWeight.w500, letterSpacing: 0);
    if (e.status == HCalendarEventStatus.unconfirmed) {
      return HPressable(
        onTap: c.w.onEventTap == null ? null : () => c.w.onEventTap!(e),
        semanticLabel: c.semantics(e),
        builder: (context, s) => _Dashed(
          radius: HeroRadius.rMd,
          child: Container(
            height: _K.chip,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle.copyWith(color: hero.moss700),
                  ),
                ),
                const SizedBox(width: 6),
                _ConfirmLink(
                  label: c.labels.confirm,
                  height: 1.5,
                  onTap: c.w.onConfirm == null ? null : () => c.w.onConfirm!(e),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final missed = e.status == HCalendarEventStatus.missed;
    final tone = _tone(c, e);
    // By status, a chip takes its status fill; by hue, it sits on the cell with a hue bar.
    final bg = c.byStatus
        ? tone.bg
        : missed
        ? hero.dangerBg
        : !inMonth
        ? hero.surfaceHover
        : onSelected
        ? hero.bg
        : hero.surface;
    final fg = c.byStatus
        ? tone.fg
        : missed
        ? hero.dangerText
        : (inMonth ? hero.text : hero.textMuted);
    final icon = _statusIcon(hero, e.status);
    return HPressable(
      onTap: c.w.onEventTap == null ? null : () => c.w.onEventTap!(e),
      semanticLabel: c.semantics(e),
      builder: (context, s) => Container(
        height: _K.chip,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(HeroRadius.rMd)),
        clipBehavior: Clip.hardEdge,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: _K.hueBar, color: tone.bar),
            const SizedBox(width: 6),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle.copyWith(color: fg),
                ),
              ),
            ),
            if (icon != null) ...[const SizedBox(width: 6), Center(child: icon)],
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Time grid (week and day)
// ---------------------------------------------------------------------------

/// Events laid into side-by-side lanes where they overlap.
List<({HCalendarEvent e, int lane, int lanes})> _lanes(List<HCalendarEvent> events, double minMinutes) {
  final sorted = [...events]..sort((a, b) => a.start.compareTo(b.start));
  final out = <({HCalendarEvent e, int lane, int lanes})>[];
  var cluster = <({HCalendarEvent e, int lane})>[];
  var laneEnds = <DateTime>[];
  DateTime? clusterEnd;
  DateTime visualEnd(HCalendarEvent e) {
    final min = e.start.add(Duration(minutes: minMinutes.ceil()));
    return e.end.isAfter(min) ? e.end : min;
  }

  void flush() {
    for (final x in cluster) {
      out.add((e: x.e, lane: x.lane, lanes: laneEnds.length));
    }
    cluster = [];
    laneEnds = [];
    clusterEnd = null;
  }

  for (final e in sorted) {
    if (clusterEnd != null && !e.start.isBefore(clusterEnd!)) flush();
    var lane = laneEnds.indexWhere((end) => !e.start.isBefore(end));
    if (lane == -1) {
      lane = laneEnds.length;
      laneEnds.add(visualEnd(e));
    } else {
      laneEnds[lane] = visualEnd(e);
    }
    cluster.add((e: e, lane: lane));
    final end = visualEnd(e);
    clusterEnd = clusterEnd == null || end.isAfter(clusterEnd!) ? end : clusterEnd;
  }
  flush();
  return out;
}

class _TimeGrid extends StatefulWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  final List<DateTime> days;
  final bool compact;
  const _TimeGrid({required this.c, required this.days, required this.compact});

  @override
  State<_TimeGrid> createState() => _TimeGridState();
}

/// A lifted event: where it is now, snapped (calendar.md, "Moving").
class _Lift {
  final HCalendarEvent e;
  final double grabDy;
  int day;
  int minutes;
  _Lift(this.e, this.grabDy, this.day, this.minutes);
}

class _TimeGridState extends State<_TimeGrid> {
  late final ScrollController _scroll;
  Timer? _tick;
  late DateTime _now;
  final _gridKey = GlobalKey();

  /// The quarter hour under the pointer, for the add ghost.
  ({int day, int minutes})? _hover;
  _Lift? _lift;

  _Ctx get c => widget.c;
  HeroPalette get hero => c.hero;
  double get _hour => widget.compact ? _K.hourCompact : _K.hourWide;
  double get _inset => widget.compact ? _K.gridInsetCompact : 0;
  double get _span => (c.w.dayEnd - c.w.dayStart).inMinutes / 60 * _hour;
  double get _height => _span + _inset * 2;

  @override
  void initState() {
    super.initState();
    _now = c.w.now ?? DateTime.now();
    if (c.w.now == null) {
      _tick = Timer.periodic(const Duration(minutes: 1), (_) => setState(() => _now = DateTime.now()));
    }
    _scroll = ScrollController(initialScrollOffset: _initialOffset());
  }

  @override
  void didUpdateWidget(_TimeGrid old) {
    super.didUpdateWidget(old);
    if (c.w.now != null) _now = c.w.now!;
  }

  @override
  void dispose() {
    _tick?.cancel();
    _scroll.dispose();
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  // -- Geometry, in the grid's own coordinates ---------------------------------

  double get _gutter => widget.compact ? _K.gutterCompact : _K.gutterWide;
  double get _columnsLeft => widget.compact ? 0 : _gutter;

  Size get _gridSize => (_gridKey.currentContext?.findRenderObject() as RenderBox?)?.size ?? Size.zero;

  Offset? _local(Offset global) {
    final box = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.globalToLocal(global);
  }

  int _dayAt(double x) {
    if (widget.days.length == 1) return 0;
    final width = (_gridSize.width - _columnsLeft) / widget.days.length;
    return ((x - _columnsLeft) / width).floor().clamp(0, widget.days.length - 1);
  }

  /// Minutes from midnight at [y], down to the quarter hour, kept inside the day.
  int _minutesAt(double y, {Duration length = const Duration(minutes: _K.snapMinutes)}) {
    final raw = c.w.dayStart.inMinutes + (y - _inset) / _hour * 60;
    final snapped = (raw / _K.snapMinutes).floor() * _K.snapMinutes;
    final last = math.max(c.w.dayStart.inMinutes, c.w.dayEnd.inMinutes - length.inMinutes);
    return snapped.clamp(c.w.dayStart.inMinutes, last);
  }

  double _yOfMinutes(int m) => _inset + (m - c.w.dayStart.inMinutes) / 60 * _hour;

  DateTime _at(int day, int minutes) {
    final d = widget.days[day];
    return DateTime(d.year, d.month, d.day, minutes ~/ 60, minutes % 60);
  }

  // -- Adding ----------------------------------------------------------------

  void _hoverAt(Offset local) {
    if (_lift != null) return;
    final next = (day: _dayAt(local.dx), minutes: _minutesAt(local.dy));
    if (next != _hover) setState(() => _hover = next);
  }

  void _createAt(Offset local) {
    final day = _dayAt(local.dx);
    final minutes = _minutesAt(local.dy);
    setState(() => _hover = (day: day, minutes: minutes));
    c.w.onCreate!(_at(day, minutes));
  }

  // -- Moving ----------------------------------------------------------------

  /// A lane pill; an unassigned one lifts like a block and drops onto the grid (calendar.md, "Unassigned").
  Widget _pill(HCalendarEvent e) {
    final pill = _AllDayPill(c: c, e: e);
    if (!e.unassigned) return pill;
    return Opacity(opacity: _lift?.e.id == e.id ? 0.4 : 1, child: _movable(e, pill));
  }

  void _liftStart(HCalendarEvent e, Offset global) {
    final local = _local(global);
    if (local == null) return;
    // An unassigned pill has no place on the grid yet: it is held by its top edge, at the pointer.
    final top = e.unassigned ? local.dy : _y(e.start) + 1;
    final day = widget.days.indexWhere((d) => _same(d, e.start));
    HardwareKeyboard.instance.addHandler(_onKey);
    setState(() {
      _hover = null;
      _lift = _Lift(
        e,
        local.dy - top,
        math.max(0, day),
        e.unassigned ? _minutesAt(local.dy, length: e.duration) : _minutes(e.start),
      );
    });
  }

  void _liftMove(Offset global) {
    final lift = _lift;
    final local = _local(global);
    if (lift == null || local == null) return;
    final day = widget.compact ? lift.day : _dayAt(local.dx);
    final minutes = _minutesAt(local.dy - lift.grabDy, length: lift.e.duration);
    if (day != lift.day || minutes != lift.minutes) {
      setState(() {
        lift
          ..day = day
          ..minutes = minutes;
      });
    }
  }

  void _liftEnd() {
    final lift = _lift;
    HardwareKeyboard.instance.removeHandler(_onKey);
    if (lift == null) return;
    setState(() => _lift = null);
    final to = _at(lift.day, lift.minutes);
    if (lift.e.unassigned || !to.isAtSameMomentAs(lift.e.start)) c.w.onEventMoved!(lift.e, to);
  }

  void _liftCancel() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    if (_lift != null) setState(() => _lift = null);
  }

  bool _onKey(KeyEvent event) {
    if (_lift != null && event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
      _liftCancel();
      return true;
    }
    return false;
  }

  /// Mouse drags at once; touch after a long press, so the drag never fights the scroll.
  Widget _movable(HCalendarEvent e, Widget child) {
    if (!c.canMove(e)) return child;
    return GestureDetector(
      supportedDevices: const {PointerDeviceKind.touch, PointerDeviceKind.stylus},
      onLongPressStart: (d) => _liftStart(e, d.globalPosition),
      onLongPressMoveUpdate: (d) => _liftMove(d.globalPosition),
      onLongPressEnd: (_) => _liftEnd(),
      onLongPressCancel: _liftCancel,
      child: GestureDetector(
        supportedDevices: const {PointerDeviceKind.mouse},
        onPanStart: (d) => _liftStart(e, d.globalPosition),
        onPanUpdate: (d) => _liftMove(d.globalPosition),
        onPanEnd: (_) => _liftEnd(),
        onPanCancel: _liftCancel,
        child: MouseRegion(cursor: SystemMouseCursors.grab, child: child),
      ),
    );
  }

  /// The slot under the pointer (calendar.md, "Adding").
  Widget? _ghost(double colWidth) {
    final h = _hover;
    if (h == null || c.w.onCreate == null || _lift != null) return null;
    final left = widget.compact ? _gutter + HeroSpacing.s2 : _columnsLeft + h.day * colWidth + HeroSpacing.s1;
    final width = widget.compact ? colWidth - _gutter - HeroSpacing.s4 : colWidth - HeroSpacing.s2;
    return Positioned(
      left: left,
      width: width,
      top: _yOfMinutes(h.minutes) + 1,
      height: math.max(_K.ghostMin, _K.snapMinutes / 60 * _hour - 2),
      child: IgnorePointer(
        child: _Dashed(
          radius: HeroRadius.rLg,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s2),
            alignment: Alignment.centerLeft,
            child: Text(
              '+ ${c.labels.time(_at(h.day, h.minutes))}',
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: _eventDetail.copyWith(color: hero.moss700, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }

  /// The lifted copy, following the pointer.
  Widget? _lifted(double colWidth) {
    final lift = _lift;
    if (lift == null) return null;
    final to = _at(lift.day, lift.minutes);
    final left = widget.compact ? _gutter + HeroSpacing.s2 : _columnsLeft + lift.day * colWidth + HeroSpacing.s1;
    final width = widget.compact ? colWidth - _gutter - HeroSpacing.s4 : colWidth - HeroSpacing.s2;
    final top = _yOfMinutes(lift.minutes) + 1;
    final height = math.max(_K.minBlock, _yOfMinutes(lift.minutes + lift.e.duration.inMinutes) - top - 1);
    final when = widget.days.length > 1 ? '${_weekdaysShort[to.weekday - 1]} ${c.labels.time(to)}' : c.labels.time(to);
    return Positioned(
      left: left,
      width: width,
      top: top,
      child: IgnorePointer(
        child: Opacity(
          opacity: 0.95,
          child: DecoratedBox(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(HeroRadius.rLg), boxShadow: hero.shadowLift),
            child: _Block(
              c: c,
              e: HCalendarEvent(
                id: lift.e.id,
                title: lift.e.title,
                start: to,
                end: to.add(lift.e.duration),
                detail: when,
                hue: lift.e.hue,
                status: lift.e.status,
              ),
              height: height,
            ),
          ),
        ),
      ),
    );
  }

  /// Opens scrolled to now on today, else to the first event, an hour above it.
  double _initialOffset() {
    DateTime? anchor;
    if (widget.days.any((d) => _same(d, c.today))) {
      anchor = _now;
    } else {
      final first = [for (final d in widget.days) ...c.on(d, allDay: false)]
        ..sort((a, b) => _minutes(a.start).compareTo(_minutes(b.start)));
      anchor = first.firstOrNull?.start;
    }
    if (anchor == null) return 0;
    return math.max(0, _y(anchor) - _hour);
  }

  int _minutes(DateTime t) => t.hour * 60 + t.minute;

  double _y(DateTime t) {
    final m = (_minutes(t) - c.w.dayStart.inMinutes).clamp(0, (c.w.dayEnd - c.w.dayStart).inMinutes);
    return _inset + m / 60 * _hour;
  }

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final allDay = [for (final d in widget.days) c.on(d, allDay: true)];
    final anyAllDay = allDay.any((l) => l.isNotEmpty);
    final unassigned = [for (final d in widget.days) c.on(d, unassigned: true)];
    final anyUnassigned = unassigned.any((l) => l.isNotEmpty);
    final gutter = widget.compact ? _K.gutterCompact : _K.gutterWide;

    final grid = SizedBox(
      key: _gridKey,
      height: _height,
      child: LayoutBuilder(
        builder: (context, box) {
          final colWidth = (box.maxWidth - _columnsLeft) / widget.days.length;
          final ghost = _ghost(colWidth);
          final lifted = _lifted(colWidth);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              ..._hourLines(gutter),
              // Empty space adds (calendar.md, "Adding"); events above it take their own taps.
              if (c.w.onCreate != null)
                Positioned.fill(
                  left: _columnsLeft,
                  // Out of the semantics tree: a screen reader tap lands on the layer's centre, a time nobody chose. New
                  // session is the accessible way to add.
                  child: ExcludeSemantics(
                    child: MouseRegion(
                      cursor: SystemMouseCursors.cell,
                      onHover: (e) => _hoverAt(e.localPosition + Offset(_columnsLeft, 0)),
                      onExit: (_) => setState(() => _hover = null),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (d) => _createAt(d.localPosition + Offset(_columnsLeft, 0)),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                left: _columnsLeft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, d) in widget.days.indexed)
                      Expanded(
                        child: _column(d, first: i == 0, gutter: gutter),
                      ),
                  ],
                ),
              ),
              ?ghost,
              if (widget.compact) ..._nowLineCompact(gutter),
              ?lifted,
            ],
          );
        },
      ),
    );

    if (widget.compact) {
      final card = Container(
        decoration: BoxDecoration(
          color: hero.surface,
          borderRadius: BorderRadius.circular(HeroRadius.r2xl),
          border: Border.all(color: hero.bg),
        ),
        clipBehavior: Clip.antiAlias,
        child: c.bounded ? SingleChildScrollView(controller: _scroll, child: grid) : grid,
      );
      // Unassigned then all-day pills above the day, here so an unassigned one can be dragged onto the grid.
      final pills = [...unassigned.first, ...allDay.first];
      if (pills.isEmpty) return card;
      return Column(
        mainAxisSize: c.bounded ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final e in pills) ...[_pill(e), const SizedBox(height: HeroSpacing.s2)],
          if (c.bounded) Expanded(child: card) else card,
        ],
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: hero.bg,
        borderRadius: BorderRadius.circular(HeroRadius.r2xl),
        border: Border.all(color: hero.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: c.bounded ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(gutter),
          // Unassigned above All day (calendar.md, "Unassigned").
          if (anyUnassigned) _allDayLane(gutter, unassigned, label: c.labels.unassigned),
          if (anyAllDay) _allDayLane(gutter, allDay),
          if (c.bounded)
            Expanded(
              child: SingleChildScrollView(controller: _scroll, child: grid),
            )
          else
            grid,
        ],
      ),
    );
  }

  List<Widget> _hourLines(double gutter) {
    final firstHour = (c.w.dayStart.inMinutes / 60).ceil();
    final lastHour = (c.w.dayEnd.inMinutes / 60).floor();
    final lineLeft = widget.compact ? gutter : gutter;
    return [
      for (var h = firstHour; h <= lastHour; h++) ...[
        Positioned(
          left: lineLeft,
          right: 0,
          top: _y(DateTime(2000, 1, 1, h)),
          child: Container(height: 1, color: hero.border),
        ),
        Positioned(
          left: widget.compact ? HeroSpacing.s2 : 0,
          width: widget.compact ? HeroSpacing.s8 : gutter - HeroSpacing.s2,
          top: _y(DateTime(2000, 1, 1, h)) - 8,
          child: Text(
            widget.compact ? c.labels.compactHour(h) : c.labels.hour(h),
            textAlign: TextAlign.right,
            // "10am" runs a little past the 32 slot, as on the board; never clipped.
            softWrap: false,
            overflow: TextOverflow.visible,
            style: HeroType.textXs.copyWith(
              height: _K.tight,
              letterSpacing: 0,
              color: hero.textSubtle,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    ];
  }

  Widget _column(DateTime d, {required bool first, required double gutter}) {
    final isToday = _same(d, c.today);
    final timed = c.on(d, allDay: false);
    final laid = _lanes(timed, _K.minBlock / _hour * 60);
    return LayoutBuilder(
      builder: (context, box) {
        final hero = HeroTheme.of(context);
        final left = widget.compact ? gutter + HeroSpacing.s2 : HeroSpacing.s1;
        final right = widget.compact ? HeroSpacing.s2 : HeroSpacing.s1;
        final usable = box.maxWidth - left - right;
        // The tint and rule ignore the pointer, so a tap on empty space reaches the add layer beneath.
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isToday && !widget.compact ? hero.moss50.withValues(alpha: 0.6) : null,
                    border: widget.compact ? null : Border(left: BorderSide(color: hero.border)),
                  ),
                ),
              ),
            ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                for (final x in laid)
                  Positioned(
                    top: _y(x.e.start) + 1,
                    left: left + x.lane * (usable / x.lanes),
                    width: usable / x.lanes - (x.lanes > 1 ? 2 : 0),
                    child: Opacity(
                      opacity: _lift?.e.id == x.e.id ? 0.4 : 1,
                      child: _movable(
                        x.e,
                        _Block(c: c, e: x.e, height: math.max(_K.minBlock, _y(x.e.end) - _y(x.e.start) - 2)),
                      ),
                    ),
                  ),
                if (isToday && !widget.compact && _inRange(_now)) ...[
                  Positioned(
                    left: 0,
                    right: 0,
                    top: _y(_now) - 1,
                    child: IgnorePointer(child: Container(height: 2, color: hero.moss600)),
                  ),
                  Positioned(
                    left: -4,
                    top: _y(_now) - 4,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: hero.moss600, shape: BoxShape.circle),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  bool _inRange(DateTime t) {
    final m = _minutes(t);
    return m >= c.w.dayStart.inMinutes && m <= c.w.dayEnd.inMinutes;
  }

  List<Widget> _nowLineCompact(double gutter) {
    if (!widget.days.any((d) => _same(d, c.today)) || !_inRange(_now) || !_same(_now, c.today)) return const [];
    final y = _y(_now);
    return [
      Positioned(
        left: gutter - 4,
        right: 0,
        top: y - 1,
        child: Container(height: 2, color: hero.moss600),
      ),
      Positioned(
        left: gutter - 8,
        top: y - 4,
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: hero.moss600, shape: BoxShape.circle),
        ),
      ),
    ];
  }

  Widget _header(double gutter) => Container(
    height: _K.headerWide,
    decoration: BoxDecoration(
      color: hero.surface,
      border: Border(bottom: BorderSide(color: hero.border)),
    ),
    child: Row(
      children: [
        SizedBox(width: gutter),
        for (final d in widget.days)
          Expanded(
            child: HPressable(
              onTap: c.w.onDateChanged == null ? null : () => c.w.onDateChanged!(d),
              semanticLabel: hCalendarLongDate(d),
              shrink: false,
              builder: (context, s) {
                final hero = HeroTheme.of(context);
                final isToday = _same(d, c.today);
                return Container(
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: hero.border)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _weekdaysShort[d.weekday - 1],
                        style: HeroType.textSm.copyWith(
                          letterSpacing: 0,
                          color: isToday ? hero.textLink : hero.textMuted,
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (isToday)
                        Container(
                          width: _K.todayCircleWide,
                          height: _K.todayCircleWide,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: hero.moss600, shape: BoxShape.circle),
                          child: Text(
                            '${d.day}',
                            style: HeroType.titleSm.copyWith(letterSpacing: 0, color: hero.textOnPrimary),
                          ),
                        )
                      else
                        Text('${d.day}', style: HeroType.titleSm.copyWith(letterSpacing: 0, color: hero.text)),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    ),
  );

  Widget _allDayLane(double gutter, List<List<HCalendarEvent>> allDay, {String? label}) => Container(
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: hero.border)),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: gutter,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(
              right: 2,
            ), // "Unassigned" is 70 wide: lane labels sit 2 from the column (calendar.md, "Gutter")
            child: Text(
              label ?? c.labels.allDay,
              maxLines: 1,
              style: HeroType.textXs.copyWith(letterSpacing: 0, color: hero.textSubtle),
            ),
          ),
          for (final events in allDay)
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: _K.allDayLane),
                padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s1, vertical: 5),
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: hero.border)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, e) in events.indexed) ...[if (i > 0) const SizedBox(height: 2), _pill(e)],
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Wide month
// ---------------------------------------------------------------------------

List<List<DateTime>> _monthWeeks(DateTime month, int dayCount) {
  final first = DateTime(month.year, month.month, 1);
  final last = DateTime(month.year, month.month + 1, 0);
  final weeks = <List<DateTime>>[];
  for (var start = _monday(first); !start.isAfter(last); start = _add(start, 7)) {
    final days = [for (var i = 0; i < dayCount; i++) _add(start, i)];
    // A month whose last days are a weekend still starts a row only when a shown day is in it.
    if (days.any((d) => d.month == month.month) || weeks.isEmpty) weeks.add(days);
  }
  return weeks;
}

class _WideMonth extends StatelessWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  const _WideMonth({required this.c});

  static const _maxChips = 3;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final weeks = _monthWeeks(c.date, c.dayCount);
    Widget row(List<DateTime> days) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, d) in days.indexed) ...[
          if (i > 0) const SizedBox(width: 1),
          Expanded(child: _cell(d, first: weeks.first == days && i == 0)),
        ],
      ],
    );
    return Container(
      decoration: BoxDecoration(
        color: hero.border,
        borderRadius: BorderRadius.circular(HeroRadius.r2xl),
        border: Border.all(color: hero.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: c.bounded ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final (i, d) in weeks.first.indexed) ...[
                if (i > 0) const SizedBox(width: 1),
                Expanded(
                  child: Container(
                    color: hero.surface,
                    padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s3, vertical: HeroSpacing.s2),
                    child: Text(
                      _weekdaysShort[d.weekday - 1],
                      style: HeroType.titleXs.copyWith(letterSpacing: 0, color: hero.textMuted),
                    ),
                  ),
                ),
              ],
            ],
          ),
          for (final days in weeks) ...[
            const SizedBox(height: 1),
            if (c.bounded) Expanded(child: row(days)) else SizedBox(height: _K.monthRow, child: row(days)),
          ],
        ],
      ),
    );
  }

  Widget _cell(DateTime d, {required bool first}) {
    final inMonth = d.month == c.date.month;
    final isToday = _same(d, c.today);
    final events = c.on(d);
    final note = c.noteOn(d);
    final dateLabel = d.day == 1 || first ? '${d.day} ${_months[d.month - 1].substring(0, 3)}' : '${d.day}';
    return LayoutBuilder(
      builder: (context, box) {
        // Three chips then "+N more" (calendar.md), fewer when the row is short: today's date row is taller.
        const chipStep = _K.chip + HeroSpacing.s1;
        final room = box.maxHeight.isFinite
            ? box.maxHeight - HeroSpacing.s2 * 2 - (isToday ? _K.todayCircleMonth : 18)
            : double.infinity;
        var shown = math.min(events.length, _maxChips);
        while (shown > 0 && shown * chipStep + (events.length > shown ? 22 : 0) > room) {
          shown--;
        }
        return _cellBody(d, inMonth, isToday, events, note, dateLabel, shown, events.length - shown);
      },
    );
  }

  Widget _cellBody(
    DateTime d,
    bool inMonth,
    bool isToday,
    List<HCalendarEvent> events,
    String? note,
    String dateLabel,
    int shown,
    int more,
  ) {
    // A chip dragged from another day lands here and keeps its time (calendar.md, "Moving").
    return DragTarget<HCalendarEvent>(
      onWillAcceptWithDetails: (details) => !_same(details.data.start, d),
      onAcceptWithDetails: (details) {
        final e = details.data;
        c.w.onEventMoved?.call(e, DateTime(d.year, d.month, d.day, e.start.hour, e.start.minute));
      },
      builder: (context, candidates, _) => HPressable(
        onTap: c.w.onDateChanged == null ? null : () => c.w.onDateChanged!(d),
        semanticLabel: '${hCalendarLongDate(d)}, ${c.labels.events(events.length)}',
        shrink: false,
        builder: (context, s) => Stack(
          children: [
            Positioned.fill(
              child: _cellFace(
                d,
                inMonth,
                isToday,
                events,
                note,
                dateLabel,
                shown,
                more,
                target: candidates.isNotEmpty,
              ),
            ),
            // The add button shows on hover only: touch opens the day and adds from its grid (calendar.md, "Adding").
            if (c.w.onCreate != null && s.hovered)
              Positioned(
                top: HeroSpacing.s1,
                right: HeroSpacing.s1,
                child: HPressable(
                  onTap: () => c.w.onCreate!(DateTime(d.year, d.month, d.day)),
                  semanticLabel: 'Add on ${hCalendarLongDate(d)}',
                  builder: (context, b) => Container(
                    width: _K.addButton,
                    height: _K.addButton,
                    decoration: BoxDecoration(
                      color: b.hovered ? hero.border : hero.surfaceHover,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(PhosphorIconsRegular.plus, size: HeroIconSize.sm, color: hero.textMuted),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// A chip you can drag to another day, when its event moves.
  Widget _draggableChip(HCalendarEvent e, bool inMonth, bool isToday) {
    final chip = _Chip(c: c, e: e, inMonth: inMonth, onSelected: isToday);
    // An unassigned chip gets its time from the week or day grid; between days here it would land at midnight.
    if (!c.canMove(e) || e.unassigned) return chip;
    return LayoutBuilder(
      builder: (context, box) => Draggable<HCalendarEvent>(
        data: e,
        feedback: SizedBox(
          width: box.maxWidth,
          child: Opacity(
            opacity: 0.95,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(HeroRadius.rMd),
                boxShadow: hero.shadowLift,
              ),
              child: _Chip(c: c, e: e, inMonth: true, onSelected: true),
            ),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.4, child: chip),
        child: MouseRegion(cursor: SystemMouseCursors.grab, child: chip),
      ),
    );
  }

  Widget _cellFace(
    DateTime d,
    bool inMonth,
    bool isToday,
    List<HCalendarEvent> events,
    String? note,
    String dateLabel,
    int shown,
    int more, {
    required bool target,
  }) {
    return Container(
      color: isToday || target ? hero.surfaceSelected : (inMonth ? hero.bg : hero.surface),
      padding: const EdgeInsets.all(HeroSpacing.s2),
      child: ClipRect(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isToday)
              Row(
                children: [
                  Container(
                    width: _K.todayCircleMonth,
                    height: _K.todayCircleMonth,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: hero.moss600, shape: BoxShape.circle),
                    child: Text('${d.day}', style: HeroType.titleXs.copyWith(letterSpacing: 0, color: hero.textOnPrimary)),
                  ),
                  const SizedBox(width: 6),
                  Text(c.labels.today, style: HeroType.titleXs.copyWith(letterSpacing: 0, color: hero.textLink)),
                ],
              )
            else
              Text(
                dateLabel,
                style: HeroType.titleXs.copyWith(
                  letterSpacing: 0,
                  color: inMonth ? hero.text : hero.textSubtle,
                ),
              ),
            if (note != null && events.isEmpty) ...[
              const SizedBox(height: HeroSpacing.s1),
              Text(note, style: HeroType.textXs.copyWith(letterSpacing: 0, color: hero.textSubtle)),
            ],
            for (final e in events.take(shown)) ...[
              const SizedBox(height: HeroSpacing.s1),
              _draggableChip(e, inMonth, isToday),
            ],
            if (more > 0) ...[
              const SizedBox(height: HeroSpacing.s1),
              Text(
                c.labels.more(more),
                style: HeroType.textXs.copyWith(
                  letterSpacing: 0,
                  color: inMonth ? hero.textMuted : hero.textSubtle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Compact month: the dot card and the agenda
// ---------------------------------------------------------------------------

Color _dotColour(HeroPalette hero, HCalendarEventStatus s, {bool onChosen = false}) => switch (s) {
  HCalendarEventStatus.done => onChosen ? hero.tick200 : hero.successText,
  HCalendarEventStatus.partial => onChosen ? hero.cone200 : hero.warningIcon,
  HCalendarEventStatus.missed => onChosen ? hero.redpen200 : hero.dangerText,
  _ => onChosen ? hero.moss300 : hero.borderHover,
};

class _Dots extends StatelessWidget {
  final List<HCalendarEvent> events;
  final bool onChosen;
  const _Dots({required this.events, this.onChosen = false});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return SizedBox(
      height: HeroSpacing.s2,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, e) in events.take(4).indexed) ...[
            if (i > 0) const SizedBox(width: 3),
            if (e.status == HCalendarEventStatus.unconfirmed)
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: onChosen ? hero.moss200 : hero.moss500, width: 1.5),
                ),
              )
            else
              Container(
                width: _K.dot,
                height: _K.dot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _dotColour(hero, e.status, onChosen: onChosen),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// The compact month card on its own: the dot grid. Used by compact month and beside the wide day.
class _MonthCard extends StatelessWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  const _MonthCard({required this.c});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final weeks = _monthWeeks(c.date, c.dayCount);
    return Container(
      padding: const EdgeInsets.fromLTRB(HeroSpacing.s2, HeroSpacing.s2, HeroSpacing.s2, 10),
      decoration: BoxDecoration(
        color: hero.surface,
        borderRadius: BorderRadius.circular(HeroRadius.r2xl),
        border: Border.all(color: hero.bg),
        boxShadow: hero.shadowRest,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: HeroSpacing.s1, bottom: 6),
            child: Row(
              children: [
                for (final d in weeks.first)
                  Expanded(
                    child: Text(
                      _weekdaysShort[d.weekday - 1],
                      textAlign: TextAlign.center,
                      style: HeroType.textXs.copyWith(
                        letterSpacing: 0,
                        height: _K.tight,
                        fontWeight: FontWeight.w500,
                        color: hero.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (final days in weeks) _week(days),
        ],
      ),
    );
  }

  Widget _week(List<DateTime> days) {
    final notes = [for (final d in days) c.noteOn(d)];
    final folded = notes.first != null && notes.every((n) => n == notes.first);
    if (folded) {
      return Container(
        padding: const EdgeInsets.fromLTRB(HeroSpacing.s2, 10, HeroSpacing.s2, 2),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: hero.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${days.first.day} to ${days.last.day}',
                style: HeroType.textSm.copyWith(letterSpacing: 0, color: hero.textMuted),
              ),
            ),
            HBadge(label: notes.first!),
          ],
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: hero.border)),
      ),
      child: Row(
        children: [
          for (final d in days)
            Expanded(
              child: _CompactDay.dayButton(
                c,
                d,
                child: (chosen) {
                  final inMonth = d.month == c.date.month;
                  final isToday = _same(d, c.today);
                  return SizedBox(
                    height: _K.compactRow,
                    child: Column(
                      children: [
                        const SizedBox(height: 6),
                        Container(
                          width: _K.todayCircleWide,
                          height: _K.todayCircleWide,
                          alignment: Alignment.center,
                          decoration: chosen
                              ? BoxDecoration(color: hero.moss600, shape: BoxShape.circle)
                              : null,
                          child: Text(
                            '${d.day}',
                            style: HeroType.textSmStrong.copyWith(
                              letterSpacing: 0,
                              fontFeatures: const [FontFeature.tabularFigures()],
                              fontWeight: chosen ? FontWeight.w700 : (isToday ? FontWeight.w600 : FontWeight.w500),
                              color: chosen
                                  ? hero.textOnPrimary
                                  : isToday
                                  ? hero.textLink
                                  : inMonth
                                  ? hero.text
                                  : hero.textSubtle,
                            ),
                          ),
                        ),
                        const SizedBox(height: HeroSpacing.s1),
                        if (inMonth) _Dots(events: c.on(d)),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _CompactMonthWithAgenda extends StatelessWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  const _CompactMonthWithAgenda({required this.c});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _MonthCard(c: c),
      const SizedBox(height: HeroSpacing.s5),
      _Agenda(c: c),
    ],
  );
}

/// The chosen day as a list (calendar.md, "Agenda").
class _Agenda extends StatelessWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  const _Agenda({required this.c});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final events = c.on(c.date);
    final note = c.noteOn(c.date);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: HeroSpacing.s1),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(hCalendarLongDate(c.date), style: HeroType.titleBase.copyWith(color: hero.text)),
              ),
              Text(
                note ?? c.labels.events(events.length),
                style: HeroType.textSm.copyWith(letterSpacing: 0, color: hero.textMuted),
              ),
            ],
          ),
        ),
        for (final e in events) ...[const SizedBox(height: HeroSpacing.s2), _AgendaRow(c: c, e: e)],
      ],
    );
  }
}

class _AgendaRow extends StatelessWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  final HCalendarEvent e;
  const _AgendaRow({required this.c, required this.e});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final trailing = switch (e.status) {
      HCalendarEventStatus.done => HBadge(
        label: c.labels.done,
        tone: HBadgeTone.success,
        icon: PhosphorIconsRegular.check,
      ),
      HCalendarEventStatus.partial => HBadge(
        label: c.labels.partial,
        tone: HBadgeTone.warning,
        icon: PhosphorIconsRegular.userMinus,
      ),
      HCalendarEventStatus.missed => HBadge(
        label: c.labels.missed,
        tone: HBadgeTone.danger,
        icon: PhosphorIconsRegular.x,
      ),
      HCalendarEventStatus.unconfirmed => _ConfirmLink(
        label: c.labels.confirm,
        height: 1.5,
        onTap: c.w.onConfirm == null ? null : () => c.w.onConfirm!(e),
      ),
      HCalendarEventStatus.planned => Icon(
        PhosphorIconsRegular.caretRight,
        size: HeroIconSize.sm,
        color: hero.textSubtle,
      ),
    };
    final unconfirmed = e.status == HCalendarEventStatus.unconfirmed;
    final card = Container(
      padding: const EdgeInsets.only(right: HeroSpacing.s3),
      decoration: BoxDecoration(
        color: unconfirmed ? hero.bg : hero.surface,
        borderRadius: BorderRadius.circular(HeroRadius.rXl),
        border: unconfirmed ? null : Border.all(color: hero.bg),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Container(
                width: _K.agendaBar,
                decoration: BoxDecoration(
                  color: _tone(c, e).bar,
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(HeroRadius.rSm)),
                ),
              ),
            ),
            const SizedBox(width: HeroSpacing.s3),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: SizedBox(
                width: HeroSpacing.targetMin,
                child: Text(
                  e.unassigned
                      ? c.labels.noTime
                      : e.allDay
                      ? c.labels.allDay
                      : c.labels.time(e.start),
                  style: HeroType.textSmStrong.copyWith(
                    letterSpacing: 0,
                    color: hero.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            const SizedBox(width: HeroSpacing.s3),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HeroType.titleSm.copyWith(
                        letterSpacing: 0,
                        color: unconfirmed ? hero.moss700 : hero.text,
                      ),
                    ),
                    if (e.detail?.isNotEmpty ?? false)
                      Text(
                        e.detail!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HeroType.textXs.copyWith(letterSpacing: 0, color: hero.textMuted),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: HeroSpacing.s3),
            Center(child: trailing),
          ],
        ),
      ),
    );
    return HPressable(
      onTap: c.w.onEventTap == null ? null : () => c.w.onEventTap!(e),
      semanticLabel: c.semantics(e),
      builder: (context, s) => unconfirmed ? _Dashed(radius: HeroRadius.rXl, child: card) : card,
    );
  }
}

// ---------------------------------------------------------------------------
// Compact week and day: the strip, then the day's grid
// ---------------------------------------------------------------------------

class _CompactDay extends StatelessWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  const _CompactDay({required this.c});

  /// A compact day you can choose: at least 44 to hit, `selected` when chosen.
  static Widget dayButton(_Ctx c, DateTime d, {required Widget Function(bool chosen) child}) {
    final chosen = _same(d, c.date);
    return HPressable(
      onTap: c.w.onDateChanged == null ? null : () => c.w.onDateChanged!(d),
      selected: chosen,
      semanticLabel: '${hCalendarLongDate(d)}, ${c.labels.events(c.on(d).length)}',
      builder: (context, s) => child(chosen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = c.weekDays(c.date);
    final grid = _TimeGrid(c: c, days: [c.date], compact: true);
    return Column(
      mainAxisSize: c.bounded ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final (i, d) in days.indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(child: dayButton(c, d, child: (chosen) => _stripCard(d, chosen))),
            ],
          ],
        ),
        const SizedBox(height: HeroSpacing.s3),
        if (c.bounded) Expanded(child: grid) else grid,
      ],
    );
  }

  Widget _stripCard(DateTime d, bool chosen) {
    final isToday = _same(d, c.today);
    return Container(
      padding: const EdgeInsets.only(top: 6, bottom: HeroSpacing.s2),
      decoration: BoxDecoration(
        color: chosen ? hero.moss600 : hero.surface,
        borderRadius: BorderRadius.circular(HeroRadius.rXl),
        border: chosen ? null : Border.all(color: hero.bg),
        boxShadow: chosen ? hero.shadowLift : null,
      ),
      child: Column(
        children: [
          Text(
            _weekdaysShort[d.weekday - 1],
            style: HeroType.textXs.copyWith(
              letterSpacing: 0,
              height: _K.tight,
              fontWeight: FontWeight.w500,
              color: chosen ? (hero.isDark ? hero.textOnPrimary : hero.moss100) : hero.textMuted,
            ),
          ),
          const SizedBox(height: HeroSpacing.s1),
          Text(
            '${d.day}',
            style: HeroType.textBase.copyWith(
              height: 1.5,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: chosen
                  ? hero.textOnPrimary
                  : isToday
                  ? hero.textLink
                  : hero.text,
            ),
          ),
          const SizedBox(height: HeroSpacing.s1),
          _Dots(events: c.on(d), onChosen: chosen),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Wide day: the grid beside a small month
// ---------------------------------------------------------------------------

class _WideDay extends StatelessWidget {
  final _Ctx c;
  HeroPalette get hero => c.hero;
  const _WideDay({required this.c});

  @override
  Widget build(BuildContext context) {
    final grid = _TimeGrid(c: c, days: [c.date], compact: false);
    return LayoutBuilder(builder: (context, box) => box.maxWidth < _K.sideMonthFrom ? grid : _withSideMonth(grid));
  }

  Widget _withSideMonth(Widget grid) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: c.bounded ? SizedBox(height: double.infinity, child: grid) : grid,
        ),
        const SizedBox(width: HeroSpacing.s6),
        SizedBox(
          width: _K.sideMonth,
          child: _MonthCard(c: c),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// HCalendarStepper
// ---------------------------------------------------------------------------

/// Moves a calendar by its view's step and back to today (calendar.md, "Stepper").
class HCalendarStepper extends StatelessWidget {
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  /// Null hides "Today".
  final VoidCallback? onToday;

  /// The range, shown between the arrows on compact ("October 2026").
  final String? label;
  final bool compact;
  final String previousLabel;
  final String nextLabel;
  final String todayLabel;

  const HCalendarStepper({
    super.key,
    this.onPrevious,
    this.onNext,
    this.onToday,
    this.label,
    this.compact = false,
    this.previousLabel = 'Previous',
    this.nextLabel = 'Next',
    this.todayLabel = 'Today',
  });

  @override
  Widget build(BuildContext context) => compact ? _compact(HeroTheme.of(context)) : _wide(HeroTheme.of(context));

  Widget _wide(HeroPalette hero) {
    Widget arrow(IconData icon, String label, VoidCallback? onTap) => HPressable(
      onTap: onTap,
      semanticLabel: label,
      builder: (context, s) => Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: s.hovered ? hero.surfaceHover : null,
          borderRadius: BorderRadius.circular(HeroRadius.rLg),
        ),
        child: Icon(icon, size: HeroIconSize.sm, color: hero.text),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: hero.bg,
        borderRadius: BorderRadius.circular(HeroRadius.rXl),
        border: Border.all(color: hero.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          arrow(PhosphorIconsRegular.caretLeft, previousLabel, onPrevious),
          if (onToday != null) ...[
            const SizedBox(width: HeroSpacing.s1),
            HPressable(
              onTap: onToday,
              semanticLabel: todayLabel,
              builder: (context, s) => Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: s.hovered ? hero.surfaceHover : null,
                  borderRadius: BorderRadius.circular(HeroRadius.rLg),
                ),
                child: Text(todayLabel, style: HeroType.titleSm.copyWith(letterSpacing: 0, color: hero.text)),
              ),
            ),
            const SizedBox(width: HeroSpacing.s1),
          ],
          arrow(PhosphorIconsRegular.caretRight, nextLabel, onNext),
        ],
      ),
    );
  }

  Widget _compact(HeroPalette hero) {
    Widget arrow(IconData icon, String label, VoidCallback? onTap) => HPressable(
      onTap: onTap,
      semanticLabel: label,
      builder: (context, s) => SizedBox(
        width: HeroSpacing.targetMin,
        height: HeroSpacing.targetMin,
        child: Center(
          child: Container(
            width: HeroSpacing.s8,
            height: HeroSpacing.s8,
            decoration: BoxDecoration(
              color: s.hovered ? hero.surfaceHover : hero.surface,
              shape: BoxShape.circle,
              border: Border.all(color: hero.border),
            ),
            child: Icon(icon, size: HeroIconSize.sm, color: hero.text),
          ),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.translate(
          offset: const Offset(-6, 0),
          child: arrow(PhosphorIconsRegular.caretLeft, previousLabel, onPrevious),
        ),
        if (label != null)
          // In a narrow row the range scales down rather than wrap or clip (calendar.md, "Stepper").
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label!,
                maxLines: 1,
                style: HeroType.titleBase.copyWith(
                  fontFeatures: const [FontFeature.liningFigures()],
                  color: hero.text,
                ),
              ),
            ),
          ),
        Transform.translate(
          offset: const Offset(6, 0),
          child: arrow(PhosphorIconsRegular.caretRight, nextLabel, onNext),
        ),
      ],
    );
  }
}
