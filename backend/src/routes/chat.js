const express = require('express');
const config = require('../config');
const { requireAuth, requireRole } = require('../middleware/auth');
const { memoryUpload } = require('../middleware/upload');
const chatController = require('../controllers/chatController');

const router = express.Router();
router.use(requireAuth, requireRole('STUDENT'));

router.get('/conversations', chatController.getConversations);
router.post('/direct/:userId', chatController.openDirectConversation);
router.get('/:id/messages', chatController.getMessages);
router.post(
  '/:id/messages',
  memoryUpload(config.maxChatFileMb).single('file'),
  chatController.sendMessage,
);
router.get('/messages/:messageId/attachment', chatController.getMessageAttachment);

module.exports = router;
