const Document = require('../models/Document');
const { AppError } = require('../middleware/errors');
const { saveCheckedFile, filePath, deleteFile } = require('../middleware/upload');
const { checkDocumentCategory, publicCatalog, SUBJECTS } = require('../data/exams');
const { GROUP_SPECIALTIES, GROUP_LEVELS, GROUP_SIZES } = require('../data/groupOptions');
const { verifyDocument } = require('../services/verification');

function toDocument(document, user) {
  return {
    id: String(document._id),
    title: document.title,
    description: document.description,
    exam: document.exam,
    track: document.track,
    year: document.year,
    subject: document.subject,
    subjectName: SUBJECTS[document.subject]?.name || document.subject,
    type: document.type,
    sessionYear: document.sessionYear ?? null,
    originalName: document.originalName,
    mimeType: document.mimeType,
    size: document.size,
    status: document.status,
    // Only the uploader sees why a document was rejected
    check: user && String(document.uploaderId._id || document.uploaderId) === String(user._id)
      ? document.check
      : undefined,
    uploader: document.uploaderId?.fullName
      ? { id: String(document.uploaderId._id), fullName: document.uploaderId.fullName }
      : { id: String(document.uploaderId) },
    downloadCount: document.downloadCount,
    createdAt: document.createdAt,
  };
}

async function loadVisible(documentId, user) {
  const document = await Document.findById(documentId)
    .select('+fileName')
    .populate('uploaderId', 'fullName');
  const isUploader =
    document && user && String(document.uploaderId._id) === String(user._id);
  if (!document || (document.status !== 'APPROVED' && !isUploader)) {
    throw new AppError(404, 'Document not found');
  }
  return document;
}

function getCatalog(req, res) {
  res.json({
    ...publicCatalog(),
    groupSpecialties: GROUP_SPECIALTIES,
    groupLevels: GROUP_LEVELS,
    groupSizes: GROUP_SIZES,
  });
}

async function listDocuments(req, res) {
  const filter = { status: 'APPROVED' };
  for (const key of ['exam', 'track', 'year', 'subject', 'type']) {
    if (req.query[key]) filter[key] = String(req.query[key]);
  }
  if (req.query.q) {
    const escapedQuery = String(req.query.q).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    filter.$or = [
      { title: { $regex: escapedQuery, $options: 'i' } },
      { description: { $regex: escapedQuery, $options: 'i' } },
    ];
  }
  const documents = await Document.find(filter)
    .sort({ createdAt: -1 })
    .limit(100)
    .populate('uploaderId', 'fullName');
  res.json({ documents: documents.map((document) => toDocument(document, req.user)) });
}

async function getMyDocuments(req, res) {
  const documents = await Document.find({ uploaderId: req.user._id })
    .sort({ createdAt: -1 })
    .populate('uploaderId', 'fullName');
  res.json({ documents: documents.map((document) => toDocument(document, req.user)) });
}

async function getDocument(req, res) {
  const document = await loadVisible(req.params.id, req.user);
  res.json({ document: toDocument(document, req.user) });
}

async function downloadDocument(req, res) {
  const document = await loadVisible(req.params.id, req.user);
  if (!document.fileName) throw new AppError(404, 'File not found');
  await Document.updateOne({ _id: document._id }, { $inc: { downloadCount: 1 } });
  res.setHeader('Content-Type', document.mimeType);
  res.setHeader(
    'Content-Disposition',
    `attachment; filename="${encodeURIComponent(document.originalName)}"`,
  );
  res.sendFile(filePath(document.fileName));
}

async function uploadDocument(req, res) {
  const body = req.body || {};
  const title = String(body.title || '').trim();
  if (title.length < 3) {
    throw new AppError(400, 'Give the document a title (at least 3 characters)');
  }
  const categoryError = checkDocumentCategory(body);
  if (categoryError) throw new AppError(400, categoryError);
  const sessionYear = body.sessionYear ? Number(body.sessionYear) : undefined;
  if (
    ['PAST_PAPER', 'CORRECTION'].includes(body.type) &&
    !(sessionYear >= 1990 && sessionYear <= new Date().getFullYear())
  ) {
    throw new AppError(400, 'Enter the exam session year (for example 2024)');
  }

  const saved = saveCheckedFile(req.file);
  const document = await Document.create({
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
  verifyDocument(document._id).catch((err) => console.error('Document check failed', err));

  await document.populate('uploaderId', 'fullName');
  res.status(201).json({ document: toDocument(document, req.user) });
}

async function deleteDocument(req, res) {
  const document = await Document.findById(req.params.id).select('+fileName');
  if (!document) throw new AppError(404, 'Document not found');
  if (String(document.uploaderId) !== String(req.user._id)) {
    throw new AppError(403, 'You can only delete your own documents');
  }
  deleteFile(document.fileName);
  await document.deleteOne();
  res.json({ deleted: true });
}

module.exports = {
  getCatalog,
  listDocuments,
  getMyDocuments,
  getDocument,
  downloadDocument,
  uploadDocument,
  deleteDocument,
};
