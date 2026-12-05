// Age rules. Everyone who signs up (student or owner) must be 18 or older.
const MIN_AGE = 18;

/** Full years between the birth date and `now` (calendar based, so birthdays count on the right day). */
function ageOn(birthDate, now = new Date()) {
  const b = new Date(birthDate);
  let age = now.getUTCFullYear() - b.getUTCFullYear();
  const beforeBirthday = now.getUTCMonth() < b.getUTCMonth() || (now.getUTCMonth() === b.getUTCMonth() && now.getUTCDate() < b.getUTCDate());
  if (beforeBirthday) age -= 1;
  return age;
}

/** Reads a birth date sent by the app. Returns a Date or null when it is missing or invalid. */
function parseBirthDate(value) {
  if (!value) return null;
  const d = new Date(value);
  if (Number.isNaN(d.getTime()) || d > new Date()) return null;
  return d;
}

module.exports = { MIN_AGE, ageOn, parseBirthDate, AGE_ERROR: 'You must be 18 or older' };
