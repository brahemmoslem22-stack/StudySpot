// Deletes a user and everything that only makes sense with them.
//  - Groups they created are deleted for everyone (with their chat, messages and join requests).
//  - They leave every other group and group chat. Their old group messages stay
//    and show as "Deleted user".
//  - Friendships, friend requests and private chats (with their messages) are removed.
//  - Documents they uploaded are deleted (files too).
//  - Spots they own are released: they stay in the app, without an owner.
const User = require('../models/User');
const Group = require('../models/Group');
const JoinRequest = require('../models/JoinRequest');
const Conversation = require('../models/Conversation');
const Message = require('../models/Message');
const FriendRequest = require('../models/FriendRequest');
const Document = require('../models/Document');
const Spot = require('../models/Spot');
const ClaimCode = require('../models/ClaimCode');
const { deleteFile } = require('../middleware/upload');

/** Deletes conversations and all their messages, including attached files. */
async function deleteConversations(filter) {
  const conversations = await Conversation.find(filter).select('_id');
  const conversationIds = conversations.map((conversation) => conversation._id);
  if (!conversationIds.length) return;

  const messagesWithAttachments = await Message.find({
    conversationId: { $in: conversationIds },
    'attachment.fileName': { $exists: true },
  }).select('attachment.fileName');
  messagesWithAttachments.forEach((message) => deleteFile(message.attachment.fileName));

  await Message.deleteMany({ conversationId: { $in: conversationIds } });
  await Conversation.deleteMany({ _id: { $in: conversationIds } });
}

/** Deletes a study group with its chat and join requests. */
async function deleteGroup(group) {
  await JoinRequest.deleteMany({ groupId: group._id });
  await deleteConversations({ type: 'GROUP', groupId: group._id });
  await Group.deleteOne({ _id: group._id });
}

async function deleteAccount(user) {
  const userId = user._id;

  // Study groups
  const groupsCreatedByUser = await Group.find({ creatorId: userId });
  for (const group of groupsCreatedByUser) await deleteGroup(group);
  await Group.updateMany({ memberIds: userId }, { $pull: { memberIds: userId } });
  await Conversation.updateMany({ type: 'GROUP', memberIds: userId }, { $pull: { memberIds: userId } });
  await JoinRequest.deleteMany({ studentId: userId });

  // Friends and private chats
  await FriendRequest.deleteMany({ $or: [{ senderId: userId }, { receiverId: userId }] });
  await deleteConversations({ type: 'DIRECT', memberIds: userId });

  // Documents
  const uploadedDocuments = await Document.find({ uploaderId: userId }).select('+fileName');
  uploadedDocuments.forEach((document) => deleteFile(document.fileName));
  await Document.deleteMany({ uploaderId: userId });

  // Owner: release spots, forget pending claim codes
  await Spot.updateMany({ ownerId: userId }, { $set: { ownerId: null } });
  await ClaimCode.deleteMany({ userId });

  await User.deleteOne({ _id: userId });
}

module.exports = { deleteAccount, deleteGroup, deleteConversations };
