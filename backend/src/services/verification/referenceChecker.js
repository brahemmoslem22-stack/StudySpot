// The free checker, used when there is no AI key (or the AI is unreachable).
// It compares the words of the uploaded document with:
//   1. a few typical words per subject (src/data/exams.js), and
//   2. the official programmes and past papers collected by the reference scraper.
// The claimed subject must clearly be the best match, and the document must look
// like it belongs to the chosen exam. If anything is unclear, the document is rejected.
const ReferenceText = require('../../models/ReferenceText');
const config = require('../../config');
const { SUBJECTS, findTrack } = require('../../data/exams');
const { normalize, words, containsPhrase } = require('./textUtils');

// Phrases that show which exam a document belongs to.
const EXAM_MARKERS = {
  concours_ingenieurs: ['concours nationaux', 'concours national', 'cycles de formation d ingenieurs', 'classes preparatoires', 'ipei', 'ipeit', 'ipeis', 'ipein', 'prepa', 'mathematiques physique', 'physique chimie', 'physique technologie', 'biologie geologie'],
  medical_ecn: ['ecn', 'residanat', 'faculte de medecine', 'faculte de pharmacie', 'medecine dentaire', 'cas clinique', 'qcm', 'qroc'],
  bac: ['baccalaureat', 'bac', 'session principale', 'session de controle', 'الباكالوريا', 'امتحان البكالوريا', 'section'],
  lycees_pilotes: ['lycees pilotes', '9eme annee', 'neuvieme', 'المعاهد النموذجية', 'التاسعة'],
  colleges_pilotes: ['colleges pilotes', '6eme annee', 'sixieme', 'المدارس الإعدادية النموذجية', 'السادسة'],
};

const CACHE_MS = 60 * 60 * 1000;
let vocabCache = { at: 0, bySubject: {} };

/** Distinctive words per subject, learned from the scraped reference texts. */
async function learnedVocabulary() {
  if (Date.now() - vocabCache.at < CACHE_MS) return vocabCache.bySubject;
  const refs = await ReferenceText.find({ subject: { $nin: [null, ''] } }).select('subject text').lean();
  const countBySubject = {}; // subject -> Map(word -> count)
  const docFreq = new Map(); // word -> number of subjects using it
  for (const ref of refs) {
    const m = countBySubject[ref.subject] || (countBySubject[ref.subject] = new Map());
    for (const w of words(ref.text)) if (w.length >= 5 && !/^\d+$/.test(w)) m.set(w, (m.get(w) || 0) + 1);
  }
  for (const m of Object.values(countBySubject)) for (const w of m.keys()) docFreq.set(w, (docFreq.get(w) || 0) + 1);
  const subjectCount = Object.keys(countBySubject).length || 1;
  const bySubject = {};
  for (const [subject, m] of Object.entries(countBySubject)) {
    // Frequent in this subject, rare in the others
    bySubject[subject] = [...m.entries()]
      .filter(([, c]) => c >= 3)
      .map(([w, c]) => [w, c * Math.log(1 + subjectCount / docFreq.get(w))])
      .sort((a, b) => b[1] - a[1])
      .slice(0, 150)
      .map(([w]) => w);
  }
  vocabCache = { at: Date.now(), bySubject };
  return bySubject;
}

function hitsFor(normalizedText, vocabulary) {
  let hits = 0;
  for (const term of new Set(vocabulary)) if (containsPhrase(normalizedText, term)) hits += 1;
  return hits;
}

/** Returns { approved, confidence, reasons } */
async function checkWithReferences(doc, text, { vocabulary } = {}) {
  const n = normalize(text);
  const learned = vocabulary || (await learnedVocabulary());
  const track = findTrack(doc.exam, doc.track);
  const reasons = [];

  // 1. Subject: compare the chosen subject with the other subjects of the track
  const scores = {};
  for (const s of track.subjects) {
    const vocab = [...(SUBJECTS[s].keywords || []), ...(learned[s] || [])];
    scores[s] = hitsFor(n, vocab);
  }
  const claimed = scores[doc.subject] || 0;
  const bestOther = Math.max(0, ...Object.entries(scores).filter(([s]) => s !== doc.subject).map(([, v]) => v));
  const bestOtherName = Object.entries(scores).find(([s, v]) => s !== doc.subject && v === bestOther)?.[0];
  if (claimed < 5) reasons.push('We could not recognise enough words from this subject in the document.');
  else if (bestOther > claimed) reasons.push(`The document looks more like ${SUBJECTS[bestOtherName].name} than ${SUBJECTS[doc.subject].name}.`);

  // 2. Exam: it must not clearly belong to another exam
  const own = (EXAM_MARKERS[doc.exam] || []).some((m) => containsPhrase(n, m));
  const others = Object.entries(EXAM_MARKERS).filter(([e, list]) => e !== doc.exam && list.some((m) => containsPhrase(n, m))).map(([e]) => e);
  if (!own && others.length) reasons.push('The document seems to belong to another national exam.');
  if (['PAST_PAPER', 'CORRECTION'].includes(doc.type) && !own) reasons.push('A past paper must show the name of its national exam, and we could not find it.');

  // Confidence: enough subject words, and the chosen subject clearly ahead of the others
  const strength = Math.min(1, claimed / 12);
  const lead = claimed === 0 ? 0 : claimed / (claimed + bestOther * 0.5);
  const confidence = Math.round(strength * lead * (own ? 1 : 0.85) * 100) / 100;
  if (!reasons.length && confidence < config.ai.minConfidence) reasons.push('We were not sure enough that this document fits your choice. Check the subject and exam, or add a clearer file.');

  return { approved: reasons.length === 0, confidence, reasons };
}

function clearCache() {
  vocabCache = { at: 0, bySubject: {} };
}

module.exports = { checkWithReferences, EXAM_MARKERS, clearCache };
