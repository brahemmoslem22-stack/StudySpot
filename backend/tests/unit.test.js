// Unit tests: no database and no internet needed.   npm test
const test = require('node:test');
const assert = require('node:assert');
const fs = require('fs');
const path = require('path');

const { parseOpeningHours, isOpenAt } = require('../src/services/openingHours');
const { parseListPage, parseDetailPage } = require('../src/services/scraper/workin');
const { toSpotData } = require('../src/services/scraper/osm');
const { findContacts } = require('../src/services/scraper/contactFinder');
const { guessSubject } = require('../src/services/scraper/referenceScraper');
const { decide } = require('../src/services/verification/aiChecker');
const { checkWithReferences } = require('../src/services/verification/referenceChecker');
const { extractText } = require('../src/services/verification/textExtractor');
const { nextSession, matchScore, looksLikeLink } = require('../src/services/groupHelpers');
const { checkDocumentCategory, publicCatalog } = require('../src/data/exams');
const { detectType } = require('../src/middleware/upload');

const fixture = (name) => fs.readFileSync(path.join(__dirname, 'fixtures', name));
const at = (day, h, m = 0) => {
  // 2026-11-30 is a Monday
  const d = new Date(2026, 10, 29 + day, h, m);
  return d;
};

test('opening hours: OpenStreetMap format', () => {
  assert.strictEqual(isOpenAt('Mo-Fr 09:00-18:00; Sa 10:00-14:00', at(1, 10)), true);
  assert.strictEqual(isOpenAt('Mo-Fr 09:00-18:00; Sa 10:00-14:00', at(1, 19)), false);
  assert.strictEqual(isOpenAt('Mo-Fr 09:00-18:00; Sa 10:00-14:00', at(6, 11)), true);
  assert.strictEqual(isOpenAt('Mo-Fr 09:00-18:00; Sa 10:00-14:00', at(0, 11)), false);
  assert.strictEqual(isOpenAt('24/7', at(0, 3)), true);
});

test('opening hours: French text from workin.space', () => {
  assert.strictEqual(isOpenAt('Lun–Ven : 9h–18h, Sam–Dim : fermé', at(2, 9, 30)), true);
  assert.strictEqual(isOpenAt('Lun–Ven : 9h–18h, Sam–Dim : fermé', at(6, 12)), false);
});

test('opening hours: unknown text stays unknown', () => {
  assert.strictEqual(parseOpeningHours(''), null);
  assert.strictEqual(isOpenAt('call us', at(1, 10)), null);
});

test('workin.space list page: finds space pages and city pages', () => {
  const { details, cities } = parseListPage(fixture('workin_list.html').toString());
  assert.deepStrictEqual(details.sort(), ['https://workin.space/fr/tunisie/ariana/moon-coworking-space', 'https://workin.space/fr/tunisie/sousse/code-hub-sousse']);
  assert.ok(cities.includes('https://workin.space/fr/tunisie/sousse'));
});

test('workin.space detail page: reads name, address, hours, prices, amenities, photos', () => {
  const spot = parseDetailPage(fixture('workin_detail.html').toString(), 'https://workin.space/fr/tunisie/sousse/code-hub-sousse');
  assert.strictEqual(spot.name, 'Code Hub Sousse');
  assert.strictEqual(spot.city, 'Sousse');
  assert.strictEqual(spot.sourceId, 'sousse/code-hub-sousse');
  assert.match(spot.address, /Av\. du 20 Mars 1956, 4000 Sousse/);
  assert.strictEqual(spot.openingHours, 'Lun–Ven : 9h–18h, Sam–Dim : fermé');
  assert.deepStrictEqual(spot.prices.map((p) => p.label), ['Private office', 'Open space desk']);
  assert.match(spot.prices[1].price, /15 TND/);
  for (const a of ['Wi-Fi', 'Air conditioning', 'Printer', 'Meeting rooms', 'Kitchen']) assert.ok(spot.amenities.includes(a), a);
  assert.strictEqual(spot.photos.length, 2);
  assert.strictEqual(spot.email, ''); // workin.space's own email is ignored
});

test('OpenStreetMap element becomes a spot', () => {
  const s = toSpotData({ type: 'node', id: 42, lat: 36.8, lon: 10.18, tags: { amenity: 'coworking_space', name: 'Cogite', phone: '+216 71 000 000', email: 'Hi@Cogite.tn', internet_access: 'wlan', 'addr:city': 'Tunis' } });
  assert.strictEqual(s.type, 'COWORKING');
  assert.strictEqual(s.email, 'hi@cogite.tn');
  assert.deepStrictEqual(s.location.coordinates, [10.18, 36.8]);
  assert.ok(s.amenities.includes('Wi-Fi'));
  assert.strictEqual(toSpotData({ type: 'node', id: 1, tags: { name: 'No position' } }), null);
});

test('contact finder: mailto, tel and plain text', () => {
  assert.deepStrictEqual(
    { ...findContacts('<a href="mailto:hello@space.tn">Mail</a><a href="tel:+21671123456">Call</a>'), contactLink: undefined },
    { email: 'hello@space.tn', phone: '+21671123456', contactLink: undefined },
  );
  const found = findContacts('<body>Écrivez-nous : info@space.tn ou appelez le 98 123 456. <a href="/contact">Contact</a></body>');
  assert.strictEqual(found.email, 'info@space.tn');
  assert.strictEqual(found.phone, '98123456');
  assert.strictEqual(found.contactLink, '/contact');
});

test('reference scraper guesses the subject from the URL', () => {
  assert.strictEqual(guessSubject('https://x.tn/docs/Programme_Physique_MP.pdf', ''), 'physics');
  assert.strictEqual(guessSubject('https://x.tn/a.pdf', 'Programme de chimie organique'), 'chemistry');
});

test('AI decision: approve only when everything matches and confidence is high', () => {
  const good = { readable: true, matches_exam: true, matches_track: true, matches_subject: true, matches_type: true, matches_session_year: true, is_spam_or_offensive: false, is_blank_or_unusable: false, looks_copyrighted_commercial: false, detected_subject: 'Mathematics', confidence: 0.92, reasons: [] };
  assert.strictEqual(decide(good, { sessionYear: 2023 }).approved, true);
  assert.strictEqual(decide({ ...good, confidence: 0.5 }, {}).approved, false); // unsure → reject
  const wrong = decide({ ...good, matches_subject: false, detected_subject: 'Physics' }, {});
  assert.strictEqual(wrong.approved, false);
  assert.match(wrong.reasons[0], /Physics/);
  assert.strictEqual(decide({ ...good, looks_copyrighted_commercial: true }, {}).approved, false);
});

test('reference check: a real maths past paper passes, a chemistry course filed as maths fails', async () => {
  const doc = { exam: 'concours_ingenieurs', track: 'MP', subject: 'maths', type: 'PAST_PAPER', sessionYear: 2023 };
  const maths = await extractText(fixture('maths_mp_2023.pdf'), 'application/pdf');
  assert.strictEqual(maths.method, 'pdf-text');
  const ok = await checkWithReferences(doc, maths.text, { vocabulary: {} });
  assert.strictEqual(ok.approved, true, ok.reasons.join(' '));

  const chem = await extractText(fixture('chemistry_notes.pdf'), 'application/pdf');
  const bad = await checkWithReferences({ ...doc, type: 'COURSE' }, chem.text, { vocabulary: {} });
  assert.strictEqual(bad.approved, false);
});

test('group helpers', () => {
  const g = { days: [1, 4], startTime: '18:00', memberIds: [1], maxMembers: 8, specialty: 'Prépa MP', level: 'Year 2', meetingPlace: 'El Manar, Tunis', isOnline: false };
  const next = nextSession(g, at(1, 19)); // Monday 19:00 → Thursday 18:00
  assert.strictEqual(next.getDay(), 4);
  const student = { role: 'STUDENT', specialty: 'Prépa MP', level: 'Year 2', city: 'Tunis', age: () => 20 };
  const member = { age: () => 20 };
  assert.strictEqual(matchScore(g, [member], student), 100);
  assert.ok(looksLikeLink('https://meet.google.com/abc'));
  assert.ok(!looksLikeLink('El Manar library'));
});

test('exam catalog and category check', () => {
  assert.strictEqual(checkDocumentCategory({ exam: 'concours_ingenieurs', track: 'MP', year: 'Year 2', subject: 'maths', type: 'TD' }), null);
  assert.ok(checkDocumentCategory({ exam: 'concours_ingenieurs', track: 'MP', year: 'Year 2', subject: 'biology', type: 'TD' }));
  assert.ok(checkDocumentCategory({ exam: 'telecom', track: 'X', year: '1', subject: 'maths', type: 'TD' }));
  assert.ok(publicCatalog().exams.length >= 5);
});

test('file type is detected from the content, not the name', () => {
  assert.strictEqual(detectType(Buffer.from('%PDF-1.4 ...')).mime, 'application/pdf');
  assert.strictEqual(detectType(Buffer.from([0xff, 0xd8, 0xff, 0xe0])).mime, 'image/jpeg');
  assert.strictEqual(detectType(Buffer.from('MZ executable')), null);
});

test('age: counted in full calendar years, 18 is the minimum', () => {
  const { ageOn, parseBirthDate, MIN_AGE } = require('../src/services/age');
  const now = new Date('2026-12-05T10:00:00Z');
  assert.strictEqual(ageOn('2008-12-05', now), 18); // 18th birthday today
  assert.strictEqual(ageOn('2008-12-06', now), 17); // tomorrow
  assert.strictEqual(ageOn('2000-02-29', now), 26);
  assert.strictEqual(MIN_AGE, 18);
  assert.strictEqual(parseBirthDate(''), null);
  assert.strictEqual(parseBirthDate('not a date'), null);
  assert.strictEqual(parseBirthDate('2999-01-01'), null);
});

test('phone numbers are sent to Twilio in international format', () => {
  const { toInternationalPhone } = require('../src/services/notify');
  assert.equal(toInternationalPhone('+216 53 090 039'), '+21653090039');
  assert.equal(toInternationalPhone('53 090 039'), '+21653090039');
  assert.equal(toInternationalPhone('00216 53-090-039'), '+21653090039');
  assert.equal(toInternationalPhone('+33 6 12 34 56 78'), '+33612345678');
});
