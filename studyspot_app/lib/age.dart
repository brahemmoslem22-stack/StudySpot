/// Everyone who signs up (student or owner) must be at least this old.
const minAge = 18;
const ageError = 'You must be 18 or older';

/// Full years between [birth] and [now] (counted on the calendar, so the birthday itself counts).
int ageOn(DateTime birth, [DateTime? now]) {
  final today = now ?? DateTime.now();
  var age = today.year - birth.year;
  if (today.month < birth.month ||
      (today.month == birth.month && today.day < birth.day)) {
    age--;
  }
  return age;
}

/// "2005-03-01": the date only, so time zones can't move it to the day before.
String birthDateParam(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
