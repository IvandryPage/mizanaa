final RegExp _datePattern = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$');
final RegExp _timePattern = RegExp(
  r'^(\d{1,2})[:.](\d{2})(?:\s*([AaPp])\.?\s*[Mm]\.?)?$',
);

DateTime? parseLegacyDateTime(String? date, String? time) {
  if (date == null) {
    return null;
  }

  final dateMatch = _datePattern.firstMatch(date.trim());
  if (dateMatch == null) {
    return null;
  }

  final day = int.parse(dateMatch.group(1)!);
  final month = int.parse(dateMatch.group(2)!);
  final year = int.parse(dateMatch.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return null;
  }

  var hour = 0;
  var minute = 0;
  final timeMatch = time == null ? null : _timePattern.firstMatch(time.trim());
  if (timeMatch != null) {
    hour = int.parse(timeMatch.group(1)!);
    minute = int.parse(timeMatch.group(2)!);
    final meridiem = timeMatch.group(3)?.toLowerCase();
    if (meridiem != null) {
      hour %= 12;
      if (meridiem == 'p') {
        hour += 12;
      }
    }
  }

  if (hour > 23 || minute > 59) {
    return null;
  }

  return DateTime(year, month, day, hour, minute);
}

String? legacyDateTimeIso(String? date, String? time) =>
    parseLegacyDateTime(date, time)?.toIso8601String();

String isoNowUtc() => DateTime.now().toUtc().toIso8601String();
