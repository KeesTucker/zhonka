import '../domain/dates.dart';
import '../domain/models.dart';

/// Display text for dates and sync state, in NZ English. Controllers hand these strings to the UI.

const _weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "Today", "Tomorrow", "Friday" within the next week, else "7 Dec" (plus the year when it isn't this year).
String describeDay(DateTime day, {required DateTime today}) {
  final daysFromToday = daysBetween(today, day);
  final isWithinNextWeek = daysFromToday > 1 && daysFromToday < 7;
  final isThisYear = day.year == today.year;
  return switch (daysFromToday) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ when isWithinNextWeek => _weekdayNames[day.weekday - 1],
    _ when isThisYear => '${day.day} ${_monthNames[day.month - 1]}',
    _ => '${day.day} ${_monthNames[day.month - 1]} ${day.year}',
  };
}

/// "9:05 am", "12:30 pm".
String describeTime(DateTime time) {
  final hourOnTwelveHourClock = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minutes = time.minute.toString().padLeft(2, '0');
  final period = time.hour < 12 ? 'am' : 'pm';
  return '$hourOnTwelveHourClock:$minutes $period';
}

String describeDue(TaskDue due, {required DateTime today}) {
  final dayText = describeDay(due.day, today: today);
  return due.hasTime ? '$dayText, ${describeTime(due.moment)}' : dayText;
}

/// "Synced 9:05 am", "Synced yesterday", or the error.
String describeSyncStatus(SyncStatus status, {required DateTime today}) {
  if (status.phase == SyncPhase.syncing) return 'Syncing…';
  if (status.phase == SyncPhase.failed) return status.lastErrorMessage ?? 'Sync failed';
  final lastSyncedAt = status.lastSyncedAt;
  if (lastSyncedAt == null) return 'Not synced yet';
  final daysAgo = daysBetween(lastSyncedAt, today);
  if (daysAgo == 0) return 'Synced ${describeTime(lastSyncedAt)}';
  if (daysAgo == 1) return 'Synced yesterday';
  return 'Synced ${describeDay(dateOnly(lastSyncedAt), today: today)}';
}

String describeShareAccess({required bool canEdit}) => canEdit ? 'Can edit' : 'Can view';

String smartListTitle(SmartList smartList) => switch (smartList) {
  SmartList.today => 'Today',
  SmartList.scheduled => 'Scheduled',
  SmartList.all => 'All',
  SmartList.flagged => 'Flagged',
  SmartList.completed => 'Completed',
};
