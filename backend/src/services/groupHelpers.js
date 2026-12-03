const { tunisiaNow } = require('./openingHours');

/** Next meeting date of a group, from its days and start time (Tunisia time). */
function nextSession(group, now = tunisiaNow()) {
  if (!group.days || group.days.length === 0 || !group.startTime) return null;
  const [h, m] = group.startTime.split(':').map(Number);
  for (let add = 0; add < 8; add += 1) {
    const d = new Date(now);
    d.setDate(now.getDate() + add);
    d.setHours(h, m, 0, 0);
    if (group.days.includes(d.getDay()) && d > now) return d;
  }
  return null;
}

/**
 * tunisiaNow() builds a Date whose clock fields show Tunis time. This turns such a
 * Date back into the real moment, so the app can show it in the phone's time zone.
 */
function tunisLocalToInstant(localDate) {
  if (!localDate) return null;
  const offset = Math.round((tunisiaNow().getTime() - Date.now()) / 60000) * 60000;
  return new Date(localDate.getTime() - offset);
}

/** Smallest and biggest age of the members we know, or null. */
function ageRange(members) {
  const ages = members.map((u) => (u.age ? u.age() : null)).filter((a) => a !== null);
  if (!ages.length) return null;
  return { min: Math.min(...ages), max: Math.max(...ages) };
}

/**
 * How well a group fits a student, from 0 to 100. Simple and explainable:
 *   same specialty 40 · same level 25 · similar age 15 · same city 10 · free places 10
 */
function matchScore(group, members, student) {
  if (!student || student.role !== 'STUDENT') return null;
  let score = 0;
  if (student.specialty && student.specialty === group.specialty) score += 40;
  if (student.level && student.level === group.level) score += 25;
  const range = ageRange(members);
  const age = student.age();
  if (range && age !== null && age >= range.min - 1 && age <= range.max + 1) score += 15;
  else if (!range || age === null) score += 7; // unknown: half the points
  if (student.city && group.meetingPlace.toLowerCase().includes(student.city.toLowerCase())) score += 10;
  else if (group.isOnline) score += 10; // online groups fit any city
  if (group.memberIds.length < group.maxMembers) score += 10;
  return score;
}

const URL_RE = /^https?:\/\/\S+$/i;
function looksLikeLink(text) {
  return URL_RE.test(String(text || '').trim());
}

module.exports = { tunisLocalToInstant, nextSession, ageRange, matchScore, looksLikeLink };
