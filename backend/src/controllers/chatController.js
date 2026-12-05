const Conversation = require('../models/Conversation');
const Message = require('../models/Message');
const FriendRequest = require('../models/FriendRequest');
const User = require('../models/User');
const Group = require('../models/Group');
const { AppError } = require('../middleware/errors');
const { saveChatFile, filePath } = require('../middleware/upload');

function toMessage(message) {
  return {
    id: String(message._id),
    conversationId: String(message.conversationId),
    // senderId is null after populate when the sender deleted their account
    senderId: message.senderId ? String(message.senderId._id || message.senderId) : 'deleted',
    senderName: message.senderId ? message.senderId.fullName || null : 'Deleted user',
    text: message.text,
    attachment: message.attachment && message.attachment.kind
      ? {
          kind: message.attachment.kind,
          name: message.attachment.originalName,
          mimeType: message.attachment.mimeType,
          size: message.attachment.size,
        }
      : null,
    createdAt: message.createdAt,
  };
}

async function loadMyConversation(conversationId, user) {
  const conversation = await Conversation.findById(conversationId);
  if (
    !conversation ||
    !conversation.memberIds.some((memberId) => String(memberId) === String(user._id))
  ) {
    throw new AppError(404, 'Chat not found');
  }
  return conversation;
}

async function getConversations(req, res) {
  const conversations = await Conversation.find({ memberIds: req.user._id })
    .sort({ lastMessageAt: -1 })
    .limit(100);
  const groupIds = conversations.filter((c) => c.type === 'GROUP').map((c) => c.groupId);
  const groups = await Group.find({ _id: { $in: groupIds } }).select('name');
  const groupName = new Map(groups.map((group) => [String(group._id), group.name]));
  const otherUserIds = conversations
    .filter((conversation) => conversation.type === 'DIRECT')
    .map((conversation) =>
      conversation.memberIds.find((memberId) => String(memberId) !== String(req.user._id)),
    );
  const otherUsers = await User.find({ _id: { $in: otherUserIds } }).select('fullName');
  const userNames = new Map(otherUsers.map((user) => [String(user._id), user.fullName]));

  res.json({
    conversations: conversations.map((conversation) => {
      const otherId =
        conversation.type === 'DIRECT'
          ? String(
              conversation.memberIds.find(
                (memberId) => String(memberId) !== String(req.user._id),
              ),
            )
          : null;
      return {
        id: String(conversation._id),
        type: conversation.type,
        title:
          conversation.type === 'GROUP'
            ? groupName.get(String(conversation.groupId)) || 'Group'
            : userNames.get(otherId) || 'Friend',
        groupId: conversation.groupId ? String(conversation.groupId) : null,
        otherUserId: otherId,
        lastMessageAt: conversation.lastMessageAt,
        lastMessagePreview: conversation.lastMessagePreview,
      };
    }),
  });
}

async function openDirectConversation(req, res) {
  const pairKey = FriendRequest.pairKeyOf(req.user._id, req.params.userId);
  const friends = await FriendRequest.exists({ pairKey, status: 'ACCEPTED' });
  if (!friends) throw new AppError(403, 'You can only chat privately with friends');
  let conversation = await Conversation.findOne({ type: 'DIRECT', pairKey });
  if (!conversation) {
    conversation = await Conversation.create({
      type: 'DIRECT',
      pairKey,
      memberIds: [req.user._id, req.params.userId],
    });
  }
  res.json({ conversationId: String(conversation._id) });
}

async function getMessages(req, res) {
  const conversation = await loadMyConversation(req.params.id, req.user);
  const filter = { conversationId: conversation._id };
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
}

async function sendMessage(req, res) {
  const conversation = await loadMyConversation(req.params.id, req.user);
  const text = String(req.body?.text || '').trim().slice(0, 2000);
  if (!text && !req.file) throw new AppError(400, 'Write a message or attach a file');
  const attachment = req.file ? saveChatFile(req.file) : undefined;
  const message = await Message.create({
    conversationId: conversation._id,
    senderId: req.user._id,
    text,
    attachment,
  });
  conversation.lastMessageAt = message.createdAt;
  conversation.lastMessagePreview = text
    ? text.slice(0, 80)
    : attachment.kind === 'IMAGE'
      ? '📷 Photo'
      : `📎 ${attachment.originalName}`;
  await conversation.save();
  await message.populate('senderId', 'fullName');
  res.status(201).json({ message: toMessage(message) });
}

async function getMessageAttachment(req, res) {
  const message = await Message.findById(req.params.messageId);
  if (!message || !message.attachment?.fileName) {
    throw new AppError(404, 'File not found');
  }
  await loadMyConversation(message.conversationId, req.user);
  res.setHeader('Content-Type', message.attachment.mimeType);
  res.setHeader(
    'Content-Disposition',
    `inline; filename="${encodeURIComponent(message.attachment.originalName)}"`,
  );
  res.sendFile(filePath(message.attachment.fileName));
}

module.exports = {
  getConversations,
  openDirectConversation,
  getMessages,
  sendMessage,
  getMessageAttachment,
};
