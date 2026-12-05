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
  const convs = await Conversation.find(filter).select('_id');
  const ids = convs.map((c) => c._id);
  if (!ids.length) return;
  const withFiles = await Message.find({ conversationId: { $in: ids }, 'attachment.fileName': { $exists: true } }).select('attachment.fileName');
  withFiles.forEach((m) => deleteFile(m.attachment.fileName));
  await Message.deleteMany({ conversationId: { $in: ids } });
  await Conversation.deleteMany({ _id: { $in: ids } });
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
  const created = await Group.find({ creatorId: userId });
  for (const group of created) await deleteGroup(group);
  await Group.updateMany({ memberIds: userId }, { $pull: { memberIds: userId } });
  await Conversation.updateMany({ type: 'GROUP', memberIds: userId }, { $pull: { memberIds: userId } });
  await JoinRequest.deleteMany({ studentId: userId });

  // Friends and private chats
  await FriendRequest.deleteMany({ $or: [{ senderId: userId }, { receiverId: userId }] });
  await deleteConversations({ type: 'DIRECT', memberIds: userId });

  // Documents
  const docs = await Document.find({ uploaderId: userId }).select('+fileName');
  docs.forEach((d) => deleteFile(d.fileName));
  await Document.deleteMany({ uploaderId: userId });

  // Owner: release spots, forget pending claim codes
  await Spot.updateMany({ ownerId: userId }, { $set: { ownerId: null } });
  await ClaimCode.deleteMany({ userId });

  await User.deleteOne({ _id: userId });
}

module.exports = { deleteAccount, deleteGroup, deleteConversations };
