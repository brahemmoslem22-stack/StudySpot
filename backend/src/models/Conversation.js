const mongoose = require('mongoose');

// A chat: either the chat of a study group, or a private chat between two friends.
const conversationSchema = new mongoose.Schema(
  {
    type: { type: String, enum: ['GROUP', 'DIRECT'], required: true },
    groupId: { type: mongoose.Schema.Types.ObjectId, ref: 'Group' },
    memberIds: [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
    pairKey: { type: String }, // for DIRECT chats, same idea as FriendRequest.pairKey
    lastMessageAt: { type: Date, default: Date.now },
    lastMessagePreview: { type: String, default: '' },
  },
  { timestamps: true },
);

conversationSchema.index({ memberIds: 1, lastMessageAt: -1 });
conversationSchema.index({ groupId: 1 }, { unique: true, partialFilterExpression: { type: 'GROUP' } });
conversationSchema.index({ pairKey: 1 }, { unique: true, partialFilterExpression: { type: 'DIRECT' } });

module.exports = mongoose.model('Conversation', conversationSchema);
