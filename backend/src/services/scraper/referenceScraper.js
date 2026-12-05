// Collects official programmes and past papers to teach the free document checker
// which words belong to which subject. The texts are only used for comparison:
// they are never shown or shared in the app.
//
// Add or remove sites in SOURCES. Each source has start pages; we follow links to
// PDF files and pages on the same website, up to a limit.
const cheerio = require('cheerio');
const { PDFParse } = require('pdf-parse');
const ReferenceText = require('../../models/ReferenceText');
const { tryFetch } = require('./http');
const { SUBJECTS } = require('../../data/exams');
const { normalize } = require('../verification/textUtils');

const SOURCES = [
  // Official site of the engineering entrance exams (programmes, guides, notices)
  { exam: 'concours_ingenieurs', start: ['https://concours-ingenieurs.rnu.tn/'] },
  // Faculties of medicine / pharmacy (ECN and résidanat documents, mock exams)
  { exam: 'medical_ecn', start: ['https://fmt.rnu.tn/', 'https://fphm.rnu.tn/'] },
  // Bac past papers and programmes
  { exam: 'bac', start: ['https://www.bacweb.tn/', 'https://www.devoir.tn/', 'https://www.reviserbac.tn/', 'https://www.ecoles.com.tn/'] },
];

// Limits for each website, so one slow or broken site never blocks the others
const MAX_PAGES_PER_SITE = 40;
const MAX_MINUTES_PER_SITE = 8;
const MAX_NETWORK_ERRORS_IN_A_ROW = 3; // then we give up on that site for this run
const MAX_TEXT = 50000;

// Words in a URL or title that hint at the subject
const SUBJECT_HINTS = {
  maths: ['math', 'analyse', 'algebre', 'رياضيات'],
  physics: ['physique', 'phys', 'فيزياء'],
  chemistry: ['chimie', 'كيمياء'],
  computer_science: ['informatique', 'info', 'algorithm', 'programmation', 'إعلامية'],
  engineering_science: ['sciences-industrielles', 'si', 'genie', 'technologie'],
  biology: ['biologie', 'svt', 'sciences-naturelles', 'علوم'],
  geology: ['geologie'],
  french: ['francais', 'french'],
  english: ['anglais', 'english'],
  arabic: ['arabe', 'عربية'],
  philosophy: ['philosophie', 'فلسفة'],
  economics: ['economie'],
  management: ['gestion'],
  medicine: ['medecine', 'ecn', 'residanat', 'clinique'],
  pharmacy: ['pharmacie'],
  dentistry: ['dentaire'],
};

function guessSubject(url, text) {
  const hay = normalize(`${decodeURIComponent(url)} ${text.slice(0, 500)}`);
  let best = null;
  let bestHits = 0;
  for (const [subject, hints] of Object.entries(SUBJECT_HINTS)) {
    const hits = hints.filter((h) => hay.includes(normalize(h))).length;
    if (hits > bestHits) {
      best = subject;
      bestHits = hits;
    }
  }
  return best && SUBJECTS[best] ? best : '';
}

async function pdfText(buffer) {
  const parser = new PDFParse({ data: new Uint8Array(buffer) });
  try {
    return (await parser.getText()).text || '';
  } finally {
    await parser.destroy();
  }
}

// Crawls one website, starting from one page.
async function crawlSite(exam, startUrl) {
  const host = new URL(startUrl).host;
  const deadline = Date.now() + MAX_MINUTES_PER_SITE * 60 * 1000;
  const queue = [startUrl];
  const seen = new Set();
  const result = { saved: 0, missing: 0, stoppedBecause: '' };
  let networkErrorsInARow = 0;

  while (queue.length && seen.size < MAX_PAGES_PER_SITE) {
    if (Date.now() > deadline) {
      result.stoppedBecause = `time limit (${MAX_MINUTES_PER_SITE} min)`;
      break;
    }
    const url = queue.shift();
    if (seen.has(url)) continue;
    seen.add(url);
    const isPdf = /\.pdf(\?|$)/i.test(url);
    const { content, status, error } = await tryFetch(url, { binary: isPdf, timeoutMs: isPdf ? 60000 : 20000 });

    if (!content) {
      if (status === 404 || status === 410) {
        result.missing += 1; // dead link on their site: normal, not worth a log line each
        continue;
      }
      if (status === 0 && !error.startsWith('robots')) {
        networkErrorsInARow += 1;
        if (networkErrorsInARow >= MAX_NETWORK_ERRORS_IN_A_ROW || url === startUrl) {
          result.stoppedBecause = `site unreachable (${error})`;
          break;
        }
      }
      continue;
    }
    networkErrorsInARow = 0;

    let text = '';
    if (isPdf) {
      try {
        text = await pdfText(content);
      } catch {
        continue;
      }
    } else {
      const $ = cheerio.load(content);
      $('a[href]').each((_, a) => {
        try {
          const next = new URL($(a).attr('href'), url);
          next.hash = '';
          if (next.host === host && /^https?:$/.test(next.protocol) && !seen.has(next.href)) {
            // PDFs first: they are the programmes and papers we want
            if (/\.pdf(\?|$)/i.test(next.pathname)) queue.unshift(next.href);
            else if (queue.length < 400) queue.push(next.href);
          }
        } catch {
          /* bad link */
        }
      });
      $('script,style,nav,footer,header').remove();
      text = $('body').text();
    }
    text = text.replace(/\s+/g, ' ').trim();
    if (text.length < 500) continue;
    await ReferenceText.updateOne(
      { url },
      { $set: { url, site: host, exam, subject: guessSubject(url, text), text: text.slice(0, MAX_TEXT), scrapedAt: new Date() } },
      { upsert: true },
    );
    result.saved += 1;
  }
  return result;
}

async function scrapeReferences() {
  let total = 0;
  for (const source of SOURCES) {
    for (const startUrl of source.start) {
      const host = new URL(startUrl).host;
      console.log(`[references] ${source.exam}: reading ${host}...`);
      try {
        const r = await crawlSite(source.exam, startUrl);
        const extra = [r.missing ? `${r.missing} dead links skipped` : '', r.stoppedBecause ? `stopped: ${r.stoppedBecause}` : ''].filter(Boolean).join(', ');
        console.log(`[references] ${source.exam}: ${host} -> ${r.saved} texts saved${extra ? ` (${extra})` : ''}`);
        total += r.saved;
      } catch (err) {
        console.log(`[references] ${source.exam}: ${host} skipped after an error: ${err.message}`);
      }
    }
  }
  console.log(`[references] done: ${total} texts saved in total`);
  return total;
}

module.exports = { scrapeReferences, guessSubject, SOURCES };
