const express = require('express');
const config = require('../config');
const { requireAuth, optionalAuth } = require('../middleware/auth');
const { memoryUpload } = require('../middleware/upload');
const documentsController = require('../controllers/documentsController');

const router = express.Router();

router.get('/catalog', documentsController.getCatalog);
router.get('/documents', optionalAuth, documentsController.listDocuments);
router.get('/documents/mine', requireAuth, documentsController.getMyDocuments);
router.get('/documents/:id', optionalAuth, documentsController.getDocument);
router.get('/documents/:id/download', optionalAuth, documentsController.downloadDocument);
router.post(
  '/documents',
  requireAuth,
  memoryUpload(config.maxDocumentMb).single('file'),
  documentsController.uploadDocument,
);
router.delete('/documents/:id', requireAuth, documentsController.deleteDocument);

module.exports = router;
