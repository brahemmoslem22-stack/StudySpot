const express = require('express');
const config = require('../config');
const Document = require('../models/Document');
const { requireAuth, optionalAuth } = require('../middleware/auth');
const { AppError } = require('../middleware/errors');
const { memoryUpload, saveCheckedFile, filePath, deleteFile } = require('../middleware/upload');
const { checkDocumentCategory, publicCatalog, SUBJECTS } = require('../data/exams');
const { GROUP_SPECIALTIES, GROUP_LEVELS, GROUP_SIZES } = require('../data/groupOptions');
const { verifyDocument } = require('../services/verification');

const router = express.Router();

function toDocument(d, user) {
  return {
    id: String(d._id),
    title: d.title,
    description: d.description,
    exam: d.exam,
    track: d.track,
    year: d.year,
    subject: d.subject,
    subjectName: SUBJECTS[d.subject]?.name || d.subject,
    type: d.type,
    sessionYear: d.sessionYear ?? null,
    originalName: d.originalName,
    mimeType: d.mimeType,
    size: d.size,
    status: d.status,
    // Only the uploader sees why a document was rejected
    check: user && String(d.uploaderId._id || d.uploaderId) === String(user._id) ? d.check : undefined,
    uploader: d.uploaderId?.fullName ? { id: String(d.uploaderId._id), fullName: d.uploaderId.fullName } : { id: String(d.uploaderId) },
    downloadCount: d.downloadCount,
    createdAt: d.createdAt,
  };
}

// GET /api/catalog  - national exams, tracks, years, subjects + group form choices
router.get('/catalog', (req, res) => {
  res.json({ ...publicCatalog(), groupSpecialties: GROUP_SPECIALTIES, groupLevels: GROUP_LEVELS, groupSizes: GROUP_SIZES });
});

// GET /api/documents?q=&exam=&track=&year=&subject=&type=   (approved documents only)
router.get('/documents', optionalAuth, async (req, res) => {
  const filter = { status: 'APPROVED' };
  for (const key of ['exam', 'track', 'year', 'subject', 'type']) if (req.query[key]) filter[key] = String(req.query[key]);
  if (req.query.q) {
    const safe = String(req.query.q).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    filter.$or = [{ title: { $regex: safe, $options: 'i' } }, { description: { $regex: safe, $options: 'i' } }];
  }
  const docs = await Document.find(filter).sort({ createdAt: -1 }).limit(100).populate('uploaderId', 'fullName');
  res.json({ documents: docs.map((d) => toDocument(d, req.user)) });
});

// GET /api/documents/mine  - my uploads with their check status
router.get('/documents/mine', requireAuth, async (req, res) => {
  const docs = await Document.find({ uploaderId: req.user._id }).sort({ createdAt: -1 }).populate('uploaderId', 'fullName');
  res.json({ documents: docs.map((d) => toDocument(d, req.user)) });
});

async function loadVisible(id, user) {
  const doc = await Document.findById(id).select('+fileName').populate('uploaderId', 'fullName');
  const mine = doc && user && String(doc.uploaderId._id) === String(user._id);
  if (!doc || (doc.status !== 'APPROVED' && !mine)) throw new AppError(404, 'Document not found');
  return doc;
}

// GET /api/documents/:id
router.get('/documents/:id', optionalAuth, async (req, res) => {
  const doc = await loadVisible(req.params.id, req.user);
  res.json({ document: toDocument(doc, req.user) });
});

// GET /api/documents/:id/download
router.get('/documents/:id/download', optionalAuth, async (req, res) => {
  const doc = await loadVisible(req.params.id, req.user);
  if (!doc.fileName) throw new AppError(404, 'File not found');
  await Document.updateOne({ _id: doc._id }, { $inc: { downloadCount: 1 } });
  res.setHeader('Content-Type', doc.mimeType);
  res.setHeader('Content-Disposition', `attachment; filename="${encodeURIComponent(doc.originalName)}"`);
  res.sendFile(filePath(doc.fileName));
});

// POST /api/documents   (multipart: file + title, description, exam, track, year, subject, type, sessionYear)
router.post('/documents', requireAuth, memoryUpload(config.maxDocumentMb).single('file'), async (req, res) => {
  const body = req.body || {};
  const title = String(body.title || '').trim();
  if (title.length < 3) throw new AppError(400, 'Give the document a title (at least 3 characters)');
  const categoryError = checkDocumentCategory(body);
  if (categoryError) throw new AppError(400, categoryError);
  const sessionYear = body.sessionYear ? Number(body.sessionYear) : undefined;
  if (['PAST_PAPER', 'CORRECTION'].includes(body.type) && !(sessionYear >= 1990 && sessionYear <= new Date().getFullYear())) {
    throw new AppError(400, 'Enter the exam session year (for example 2024)');
  }

  const saved = saveCheckedFile(req.file);
  const doc = await Document.create({
    title,
    description: String(body.description || '').trim(),
    exam: body.exam,
    track: body.track,
    year: body.year,
    subject: body.subject,
    type: body.type,
    sessionYear,
    uploaderId: req.user._id,
    ...saved,
  });

  // The check can take a few seconds (or a minute for scanned files), so it runs in the
  // background. The app shows "Checking..." and refreshes the status.
  verifyDocument(doc._id).catch((err) => console.error('Document check failed', err));

  await doc.populate('uploaderId', 'fullName');
  res.status(201).json({ document: toDocument(doc, req.user) });
});

// DELETE /api/documents/:id  (uploader only)
router.delete('/documents/:id', requireAuth, async (req, res) => {
  const doc = await Document.findById(req.params.id).select('+fileName');
  if (!doc) throw new AppError(404, 'Document not found');
  if (String(doc.uploaderId) !== String(req.user._id)) throw new AppError(403, 'You can only delete your own documents');
  deleteFile(doc.fileName);
  await doc.deleteOne();
  res.json({ deleted: true });
});

module.exports = router;
