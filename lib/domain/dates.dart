/// Source of "now". The app passes `systemClock`; tests pass a fixed time.
typedef Clock = DateTime Function();

DateTime systemClock() => DateTime.now();

DateTime dateOnly(DateTime time) => DateTime(time.year, time.month, time.day);

DateTime addDays(DateTime day, int days) => DateTime(day.year, day.month, day.day + days);

/// dayNumber counts whole days, so a DST day of 23 or 25 hours still counts as one.
int dayNumber(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

int daysBetween(DateTime from, DateTime to) => dayNumber(to) - dayNumber(from);
