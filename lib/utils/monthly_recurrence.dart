DateTime monthlyDueDate(
  DateTime month,
  int dayOfMonth, {
  int hour = 9,
  int minute = 0,
}) {
  final lastDay = DateTime(month.year, month.month + 1, 0).day;
  final day = dayOfMonth.clamp(1, lastDay).toInt();
  return DateTime(month.year, month.month, day, hour, minute);
}

DateTime nextMonthlyDueDate(
  DateTime now,
  int dayOfMonth, {
  int hour = 9,
  int minute = 0,
}) {
  var due = monthlyDueDate(now, dayOfMonth, hour: hour, minute: minute);
  if (due.isBefore(now)) {
    due = monthlyDueDate(
      DateTime(now.year, now.month + 1),
      dayOfMonth,
      hour: hour,
      minute: minute,
    );
  }
  return due;
}
