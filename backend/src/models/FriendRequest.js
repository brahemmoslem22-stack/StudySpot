const mongoose = require('mongoose');

const friendRequestSchema = new mongoose.Schema(
  {
    senderId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    receiverId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    // The two ids sorted and joined, so A→B and B→A are the same pair
    pairKey: { type: String, required: true },
    status: { type: String, enum: ['PENDING', 'ACCEPTED', 'DECLINED'], default: 'PENDING' },
  },
  { timestamps: true },
);

friendRequestSchema.index({ pairKey: 1 }, { unique: true, partialFilterExpression: { status: { $in: ['PENDING', 'ACCEPTED'] } } });

friendRequestSchema.statics.pairKeyOf = (a, b) => [String(a), String(b)].sort().join(':');

module.exports = mongoose.model('FriendRequest', friendRequestSchema);
