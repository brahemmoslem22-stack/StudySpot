// Simple chat without Socket.IO:
//  - the app sends a message with a normal POST request
//  - while a chat screen is open, the app asks every 3 seconds
//    "any new messages after <date>?" with GET .../messages?after=<date>
// It is less instant than websockets, but much easier to build and to debug.
const express = require('express');
const config = require('../config');
const Conversation = require('../models/Conversation');
const Message = require('../models/Message');
const FriendRequest = require('../models/FriendRequest');
const User = require('../models/User');
const Group = require('../models/Group');
const { requireAuth, requireRole } = require('../middleware/auth');
const { AppError } = require('../middleware/errors');
const { memoryUpload, saveChatFile, filePath } = require('../middleware/upload');

const router = express.Router();
router.use(requireAuth, requireRole('STUDENT'));

function toMessage(m) {
  return {
    id: String(m._id),
    conversationId: String(m.conversationId),
    // senderId is null after populate when the sender deleted their account
    senderId: m.senderId ? String(m.senderId._id || m.senderId) : 'deleted',
    senderName: m.senderId ? m.senderId.fullName || null : 'Deleted user',
    text: m.text,
    attachment: m.attachment && m.attachment.kind
      ? { kind: m.attachment.kind, name: m.attachment.originalName, mimeType: m.attachment.mimeType, size: m.attachment.size }
      : null,
    createdAt: m.createdAt,
  };
}

async function loadMyConversation(id, user) {
  const conv = await Conversation.findById(id);
  if (!conv || !conv.memberIds.some((m) => String(m) === String(user._id))) throw new AppError(404, 'Chat not found');
  return conv;
}

// GET /api/chat/conversations  - my chats, most recent first
router.get('/conversations', async (req, res) => {
  const convs = await Conversation.find({ memberIds: req.user._id }).sort({ lastMessageAt: -1 }).limit(100);
  const groupIds = convs.filter((c) => c.type === 'GROUP').map((c) => c.groupId);
  const groups = await Group.find({ _id: { $in: groupIds } }).select('name');
  const groupName = new Map(groups.map((g) => [String(g._id), g.name]));
  const otherIds = convs.filter((c) => c.type === 'DIRECT').map((c) => c.memberIds.find((m) => String(m) !== String(req.user._id)));
  const others = await User.find({ _id: { $in: otherIds } }).select('fullName');
  const userName = new Map(others.map((u) => [String(u._id), u.fullName]));

  res.json({
    conversations: convs.map((c) => {
      const otherId = c.type === 'DIRECT' ? String(c.memberIds.find((m) => String(m) !== String(req.user._id))) : null;
      return {
        id: String(c._id),
        type: c.type,
        title: c.type === 'GROUP' ? groupName.get(String(c.groupId)) || 'Group' : userName.get(otherId) || 'Friend',
        groupId: c.groupId ? String(c.groupId) : null,
        otherUserId: otherId,
        lastMessageAt: c.lastMessageAt,
        lastMessagePreview: c.lastMessagePreview,
      };
    }),
  });
});

// POST /api/chat/direct/:userId  - open (or create) my private chat with a friend
router.post('/direct/:userId', async (req, res) => {
  const pairKey = FriendRequest.pairKeyOf(req.user._id, req.params.userId);
  const friends = await FriendRequest.exists({ pairKey, status: 'ACCEPTED' });
  if (!friends) throw new AppError(403, 'You can only chat privately with friends');
  let conv = await Conversation.findOne({ type: 'DIRECT', pairKey });
  if (!conv) conv = await Conversation.create({ type: 'DIRECT', pairKey, memberIds: [req.user._id, req.params.userId] });
  res.json({ conversationId: String(conv._id) });
});

// GET /api/chat/:id/messages?after=2026-12-01T10:00:00.000Z
// Without "after": the last 50 messages. With "after": only newer messages (polling).
router.get('/:id/messages', async (req, res) => {
  const conv = await loadMyConversation(req.params.id, req.user);
  const filter = { conversationId: conv._id };
  let query;
  if (req.query.after) {
    filter.createdAt = { $gt: new Date(req.query.after) };
    query = Message.find(filter).sort({ createdAt: 1 }).limit(200);
  } else if (req.query.before) {
    filter.createdAt = { $lt: new Date(req.query.before) };
    query = Message.find(filter).sort({ createdAt: -1 }).limit(50);
  } else {
    query = Message.find(filter).sort({ createdAt: -1 }).limit(50);
  }
  let messages = await query.populate('senderId', 'fullName');
  if (!req.query.after) messages = messages.reverse(); // oldest first for the screen
  res.json({ messages: messages.map(toMessage) });
});

// POST /api/chat/:id/messages   (multipart form: text + optional "file")
router.post('/:id/messages', memoryUpload(config.maxChatFileMb).single('file'), async (req, res) => {
  const conv = await loadMyConversation(req.params.id, req.user);
  const text = String(req.body?.text || '').trim().slice(0, 2000);
  if (!text && !req.file) throw new AppError(400, 'Write a message or attach a file');
  const attachment = req.file ? saveChatFile(req.file) : undefined;
  const message = await Message.create({ conversationId: conv._id, senderId: req.user._id, text, attachment });
  conv.lastMessageAt = message.createdAt;
  conv.lastMessagePreview = text ? text.slice(0, 80) : attachment.kind === 'IMAGE' ? '📷 Photo' : `📎 ${attachment.originalName}`;
  await conv.save();
  await message.populate('senderId', 'fullName');
  res.status(201).json({ message: toMessage(message) });
});

// GET /api/chat/messages/:messageId/attachment  - download the file of a message (members only)
router.get('/messages/:messageId/attachment', async (req, res) => {
  const message = await Message.findById(req.params.messageId);
  if (!message || !message.attachment?.fileName) throw new AppError(404, 'File not found');
  await loadMyConversation(message.conversationId, req.user);
  res.setHeader('Content-Type', message.attachment.mimeType);
  res.setHeader('Content-Disposition', `inline; filename="${encodeURIComponent(message.attachment.originalName)}"`);
  res.sendFile(filePath(message.attachment.fileName));
});

module.exports = router;
