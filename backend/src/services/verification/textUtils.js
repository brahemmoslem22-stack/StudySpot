const crypto = require('crypto');

/** Lowercase, no accents, single spaces. Arabic letters are kept. */
function normalize(text) {
  return String(text || '')
    .toLowerCase()
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}

function words(text) {
  return normalize(text).split(' ').filter((w) => w.length >= 3);
}

/** Same text in two files → same hash (used to find duplicates). */
function textHash(text) {
  const n = normalize(text);
  if (n.length < 300) return null; // too short to compare safely
  return crypto.createHash('sha256').update(n).digest('hex');
}

/** true when the normalized text contains the normalized phrase as whole words. */
function containsPhrase(normalizedText, phrase) {
  const p = normalize(phrase);
  return p.length > 0 && ` ${normalizedText} `.includes(` ${p} `);
}

module.exports = { normalize, words, textHash, containsPhrase };
