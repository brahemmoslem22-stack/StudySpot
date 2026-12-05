// Checks one uploaded document and marks it APPROVED or REJECTED.
//   1. read the text (PDF text or OCR)
//   2. basic checks: readable, not a duplicate, no offensive or copyrighted content, session year
//   3. AI check with Claude (if ANTHROPIC_API_KEY is set)
//      → if the AI is not configured or can't be reached: free check with scraped references
// Rule from the product: when unsure, reject.
const fs = require('fs');
const Document = require('../../models/Document');
const { filePath, deleteFile } = require('../../middleware/upload');
const { extractText } = require('./textExtractor');
const { basicChecks } = require('./basicChecks');
const ai = require('./aiChecker');
const { checkWithReferences } = require('./referenceChecker');

async function verifyDocument(documentId, deps = {}) {
  const doc = await Document.findById(documentId).select('+fileName');
  if (!doc || doc.status !== 'CHECKING') return null;
  const buffer = fs.readFileSync(filePath(doc.fileName));

  let result;
  try {
    let text = '';
    try {
      text = (await (deps.extractText || extractText)(buffer, doc.mimeType)).text;
    } catch (err) {
      console.warn('Text extraction failed:', err.message);
    }

    const basic = await basicChecks(doc, text);
    doc.textHash = basic.textHash || undefined;

    if (basic.reasons.length) {
      result = { method: 'BASIC', approved: false, confidence: 0, reasons: basic.reasons };
    } else if ((deps.aiEnabled ?? ai.isEnabled())) {
      try {
        const r = await (deps.checkWithAi || ai.checkWithAi)(doc, buffer, text);
        result = { method: 'AI', ...r };
      } catch (err) {
        console.warn('AI check unavailable, using the reference check instead:', err.message);
      }
    }
    if (!result) {
      const r = await (deps.checkWithReferences || checkWithReferences)(doc, text);
      result = { method: 'REFERENCE', ...r };
    }
  } catch (err) {
    console.error('Document check crashed:', err);
    result = { method: 'BASIC', approved: false, confidence: 0, reasons: ['We could not check this document. Please try again later.'] };
  }

  doc.status = result.approved ? 'APPROVED' : 'REJECTED';
  doc.check = { method: result.method, confidence: result.confidence, reasons: result.reasons, checkedAt: new Date() };
  if (!result.approved) {
    // We don't keep files that were refused
    deleteFile(doc.fileName);
    doc.fileName = undefined;
  }
  await doc.save();
  return doc;
}

module.exports = { verifyDocument };
