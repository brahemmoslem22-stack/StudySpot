// Gets the text out of an uploaded file:
//  - PDF with real text  → read directly (fast, exact)
//  - scanned PDF / photo → OCR with tesseract.js (pure JavaScript, nothing to install;
//    it downloads the French/English/Arabic language files the first time)
const { PDFParse } = require('pdf-parse');

const MIN_TEXT = 200; // fewer characters than this = probably a scan
const OCR_PAGES = 3; // OCR only the first pages to keep it fast

let workerPromise = null;
async function getOcrWorker() {
  if (!workerPromise) {
    const { createWorker } = require('tesseract.js');
    workerPromise = createWorker(['fra', 'eng', 'ara']);
  }
  return workerPromise;
}

async function ocr(imageBuffer) {
  const worker = await getOcrWorker();
  const { data } = await worker.recognize(imageBuffer);
  return data.text || '';
}

/** Returns { text, method, pages } */
async function extractText(buffer, mimeType, { ocrImpl = ocr } = {}) {
  if (mimeType === 'application/pdf') {
    const parser = new PDFParse({ data: new Uint8Array(buffer) });
    try {
      const result = await parser.getText();
      const text = (result.text || '').replace(/-- \d+ of \d+ --/g, '').trim();
      const pages = result.total || result.pages?.length || null;
      if (text.length >= MIN_TEXT) return { text, method: 'pdf-text', pages };
      // Scanned PDF: turn the first pages into images, then OCR them
      const shots = await parser.getScreenshot({ first: OCR_PAGES, scale: 2, imageDataUrl: false });
      let ocrText = '';
      for (const page of shots.pages) ocrText += `${await ocrImpl(Buffer.from(page.data))}\n`;
      return { text: ocrText.trim(), method: 'ocr', pages };
    } finally {
      await parser.destroy();
    }
  }
  return { text: (await ocrImpl(buffer)).trim(), method: 'ocr', pages: 1 };
}

module.exports = { extractText };
