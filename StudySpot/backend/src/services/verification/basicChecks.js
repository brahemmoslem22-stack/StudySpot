// Checks that don't need AI. They run first for every document.
const Document = require('../../models/Document');
const { normalize, textHash, containsPhrase } = require('./textUtils');

// Words that make a document unacceptable. Extend the list as needed.
const OFFENSIVE = ['porn', 'porno', 'xxx', 'sexe', 'casino', 'bitcoin gratuit', 'viagra', 'nique', 'putain', 'زب', 'نيك'];

// Signs that a document is a commercial book or paid content we may not share.
const COPYRIGHT_MARKERS = ['isbn', 'tous droits reserves', 'all rights reserved', 'reproduction interdite', 'droits de reproduction', 'جميع الحقوق محفوظة'];

const MIN_READABLE_CHARS = 150;

/** Returns a list of rejection reasons (empty = OK so far). */
async function basicChecks(doc, text) {
  const reasons = [];
  const n = normalize(text);

  if (n.length < MIN_READABLE_CHARS) reasons.push('We could not read enough text in this file. Upload a clearer scan or a PDF.');

  const duplicate = await Document.exists({ _id: { $ne: doc._id }, sha256: doc.sha256, status: { $ne: 'REJECTED' } });
  if (duplicate) reasons.push('This exact file is already in Study Spot.');

  const hash = textHash(text);
  if (hash && !duplicate) {
    const sameText = await Document.exists({ _id: { $ne: doc._id }, textHash: hash, status: { $ne: 'REJECTED' } });
    if (sameText) reasons.push('A document with the same content is already in Study Spot.');
  }

  if (OFFENSIVE.some((w) => containsPhrase(n, w))) reasons.push('The document contains inappropriate content.');
  if (COPYRIGHT_MARKERS.some((w) => containsPhrase(n, w))) reasons.push('The document looks like a copyrighted book or paid content.');

  if (['PAST_PAPER', 'CORRECTION'].includes(doc.type) && doc.sessionYear && !n.includes(String(doc.sessionYear))) {
    reasons.push(`We could not find the session year ${doc.sessionYear} in the document.`);
  }

  return { reasons, textHash: hash };
}

module.exports = { basicChecks, OFFENSIVE, COPYRIGHT_MARKERS };
