// The AI agent that reads an uploaded document and decides whether it really is
// study material for the national exam, track, subject and type the student chose.
// It uses Claude through the official Anthropic SDK. It needs ANTHROPIC_API_KEY in .env.
const Anthropic = require('@anthropic-ai/sdk');
const config = require('../../config');
const { EXAMS, SUBJECTS, findExam, findTrack } = require('../../data/exams');

const MAX_DIRECT_BYTES = 15 * 1024 * 1024; // bigger files: we send the extracted text instead
const MAX_TEXT_CHARS = 60000;

// The exact JSON shape Claude must answer with (structured outputs).
const RESULT_SCHEMA = {
  type: 'object',
  properties: {
    readable: { type: 'boolean', description: 'The document can be read and contains real study content' },
    matches_exam: { type: 'boolean' },
    matches_track: { type: 'boolean' },
    matches_subject: { type: 'boolean' },
    matches_type: { type: 'boolean' },
    matches_session_year: { type: ['boolean', 'null'], description: 'null when no session year was given' },
    is_spam_or_offensive: { type: 'boolean' },
    is_blank_or_unusable: { type: 'boolean' },
    looks_copyrighted_commercial: { type: 'boolean', description: 'A paid book, a commercial prep-school booklet or other content that may not be shared freely' },
    detected_subject: { type: 'string' },
    confidence: { type: 'number', description: 'From 0 to 1: how sure you are of the whole answer' },
    reasons: { type: 'array', items: { type: 'string' }, description: 'Short sentences for the student, in English. Explain every problem found.' },
  },
  required: ['readable', 'matches_exam', 'matches_track', 'matches_subject', 'matches_type', 'matches_session_year', 'is_spam_or_offensive', 'is_blank_or_unusable', 'looks_copyrighted_commercial', 'detected_subject', 'confidence', 'reasons'],
  additionalProperties: false,
};

const SYSTEM_PROMPT = `You check documents uploaded to Study Spot, a Tunisian app where students share revision material for national exams only (${EXAMS.map((e) => e.name).join('; ')}).
Students choose an exam, a track, a year, a subject and a type (COURSE, TD = exercise sheet, PAST_PAPER = official past exam paper, CORRECTION = solution of a past paper).
Decide if the document truly matches what the student chose. Documents may be in French, Arabic or English, and may be scans or phone photos.
Be strict: when you are not sure, say so with a low confidence. A wrong rejection is better than accepting off-topic, spam, offensive or copyrighted commercial content.
A past paper or correction must look like an official national exam of that session (headers such as "Concours nationaux d'entrée aux cycles de formation d'ingénieurs", "Baccalauréat", "Session ...", or the official equivalent).`;

function isEnabled() {
  return Boolean(config.ai.apiKey);
}

function describeChoice(doc) {
  const exam = findExam(doc.exam);
  const track = findTrack(doc.exam, doc.track);
  return [
    `Title given by the student: ${doc.title}`,
    doc.description ? `Description: ${doc.description}` : null,
    `Exam: ${exam?.name || doc.exam}`,
    `Track: ${track?.name || doc.track}`,
    `Year of study: ${doc.year}`,
    `Subject: ${SUBJECTS[doc.subject]?.name || doc.subject}`,
    `Type: ${doc.type}`,
    doc.sessionYear ? `Exam session year: ${doc.sessionYear}` : 'Exam session year: not given',
  ].filter(Boolean).join('\n');
}

/** Returns { approved, confidence, reasons } or throws when the AI can't be reached. */
async function checkWithAi(doc, buffer, extractedText, { client } = {}) {
  const anthropic = client || new Anthropic({ apiKey: config.ai.apiKey });

  const content = [];
  if (buffer.length <= MAX_DIRECT_BYTES && doc.mimeType === 'application/pdf') {
    content.push({ type: 'document', source: { type: 'base64', media_type: 'application/pdf', data: buffer.toString('base64') } });
  } else if (buffer.length <= MAX_DIRECT_BYTES && doc.mimeType.startsWith('image/')) {
    content.push({ type: 'image', source: { type: 'base64', media_type: doc.mimeType, data: buffer.toString('base64') } });
  } else {
    const text = extractedText.slice(0, MAX_TEXT_CHARS);
    const note = extractedText.length > MAX_TEXT_CHARS ? `(This is the first ${MAX_TEXT_CHARS} characters of a long document.)\n` : '';
    content.push({ type: 'text', text: `Text extracted from the uploaded file:\n${note}"""\n${text}\n"""` });
  }
  content.push({ type: 'text', text: `What the student chose:\n${describeChoice(doc)}\n\nCheck the document and answer with the JSON format.` });

  const response = await anthropic.beta.messages.create({
    model: config.ai.model,
    max_tokens: 4000,
    system: SYSTEM_PROMPT,
    messages: [{ role: 'user', content }],
    output_config: { effort: 'low', format: { type: 'json_schema', schema: RESULT_SCHEMA } },
    // If the model declines, the API retries on a fallback model automatically.
    betas: ['server-side-fallback-2026-07-01'],
    fallbacks: 'default',
  });

  if (response.stop_reason === 'refusal') {
    return { approved: false, confidence: 0, reasons: ['Our checker could not review this document.'] };
  }
  const textBlock = response.content.find((b) => b.type === 'text');
  if (!textBlock) throw new Error('AI returned no answer');
  const r = JSON.parse(textBlock.text);
  return decide(r, doc);
}

/** Turns the AI answer into approve/reject. "Reject if unsure." */
function decide(r, doc) {
  const reasons = [];
  if (!r.readable || r.is_blank_or_unusable) reasons.push('The document is blank or could not be read.');
  if (!r.matches_exam) reasons.push('The document does not seem to belong to this national exam.');
  if (!r.matches_track) reasons.push('The document does not seem to match this track.');
  if (!r.matches_subject) reasons.push(`The subject looks like ${r.detected_subject || 'another subject'}, not the one you chose.`);
  if (!r.matches_type) reasons.push('The document type (course, TD, past paper, correction) does not match.');
  if (doc.sessionYear && r.matches_session_year === false) reasons.push(`The document does not seem to be from the ${doc.sessionYear} session.`);
  if (r.is_spam_or_offensive) reasons.push('The document contains spam or inappropriate content.');
  if (r.looks_copyrighted_commercial) reasons.push('The document looks like copyrighted or paid content.');
  const confidence = Math.max(0, Math.min(1, Number(r.confidence) || 0));
  if (!reasons.length && confidence < config.ai.minConfidence) reasons.push('Our checker was not sure enough that this document fits your choice.');
  // Add the AI's own explanation when rejecting
  if (reasons.length) for (const extra of r.reasons || []) if (!reasons.includes(extra)) reasons.push(extra);
  return { approved: reasons.length === 0, confidence, reasons: reasons.slice(0, 6) };
}

module.exports = { isEnabled, checkWithAi, decide, RESULT_SCHEMA };
