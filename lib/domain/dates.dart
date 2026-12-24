/// Small date helpers. Days are local dates at midnight.
library;

DateTime dateOnly(DateTime time) => DateTime(time.year, time.month, time.day);

/// Minutes a user needs between asking and the first stop of a plan.
const leadMinutes = 30;

/// After this time of day (10:30) a day out is planned for a later day.
const sameDayCutoffMinutes = 10 * 60 + 30;

int minutesOfDay(DateTime time) => time.hour * 60 + time.minute;

/// The next weekend day that is still ahead: today on a Saturday or Sunday
/// morning, the Sunday on a Saturday afternoon, else the coming Saturday.
DateTime weekendDay(DateTime now) {
  final today = dateOnly(now);
  DateTime inDays(int days) =>
      DateTime(today.year, today.month, today.day + days);
  final late = minutesOfDay(now) > sameDayCutoffMinutes;
  return switch (today.weekday) {
    DateTime.saturday => late ? inDays(1) : today,
    DateTime.sunday => late ? inDays(6) : today,
    final weekday => inDays(DateTime.saturday - weekday),
  };
}
