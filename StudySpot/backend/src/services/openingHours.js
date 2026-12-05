// Understands simple opening hours so the app can show "Open now".
// Supported formats:
//   OpenStreetMap: "Mo-Fr 09:00-18:00; Sa 10:00-14:00"   or "24/7"
//   French text:   "Lun–Ven : 9h–18h, Sam : 10h-14h"
// Anything else → null (unknown). We never guess.

const DAY_CODES = {
  mo: 1, tu: 2, we: 3, th: 4, fr: 5, sa: 6, su: 0,
  lun: 1, mar: 2, mer: 3, jeu: 4, ven: 5, sam: 6, dim: 0,
};

function parseTime(t) {
  const m = String(t).trim().match(/^(\d{1,2})(?:[:h](\d{2})?)?$/i);
  if (!m) return null;
  const h = Number(m[1]);
  const min = Number(m[2] || 0);
  if (h > 24 || min > 59) return null;
  return h * 60 + min;
}

function expandDays(part) {
  const days = new Set();
  for (const piece of part.split(',')) {
    const range = piece.trim().toLowerCase().split(/\s*[-–]\s*/);
    const a = DAY_CODES[range[0]?.slice(0, range[0].length >= 3 ? 3 : 2)] ?? DAY_CODES[range[0]?.slice(0, 2)];
    const b = range[1] !== undefined ? (DAY_CODES[range[1].slice(0, 3)] ?? DAY_CODES[range[1].slice(0, 2)]) : a;
    if (a === undefined || b === undefined) return null;
    let d = a;
    for (let i = 0; i < 7; i += 1) {
      days.add(d);
      if (d === b) break;
      d = (d + 1) % 7;
    }
  }
  return days;
}

/** Returns a list of { days:Set, from, to } (minutes), or null if the text isn't understood. */
function parseOpeningHours(text) {
  const src = String(text || '').trim();
  if (!src) return null;
  if (src === '24/7') return [{ days: new Set([0, 1, 2, 3, 4, 5, 6]), from: 0, to: 24 * 60 }];
  const rules = [];
  for (const rule of src.split(/[;\n]|,\s*(?=[A-Za-zÀ-ÿ]{2,3}\b)/)) {
    const r = rule.trim();
    if (!r) continue;
    const m = r.match(/^([A-Za-zÀ-ÿ,\s–-]+?)\s*:?\s+(.+)$/);
    if (!m) return null;
    const days = expandDays(m[1].replace(/\./g, ''));
    if (!days) return null;
    if (/^(off|closed|fermé)$/i.test(m[2].trim())) continue;
    for (const span of m[2].split(',')) {
      const t = span.trim().split(/\s*[-–]\s*/);
      const from = parseTime(t[0]);
      const to = parseTime(t[1]);
      if (from === null || to === null) return null;
      rules.push({ days, from, to });
    }
  }
  return rules.length ? rules : null;
}

/** true / false, or null when unknown. `now` is a Date in Tunisia time. */
function isOpenAt(text, now = tunisiaNow()) {
  const rules = parseOpeningHours(text);
  if (!rules) return null;
  const day = now.getDay();
  const minutes = now.getHours() * 60 + now.getMinutes();
  return rules.some((r) => r.days.has(day) && minutes >= r.from && minutes < r.to);
}

// The server may run in another time zone, so we compute the time in Tunis.
function tunisiaNow() {
  return new Date(new Date().toLocaleString('en-US', { timeZone: 'Africa/Tunis' }));
}

module.exports = { parseOpeningHours, isOpenAt, tunisiaNow };
