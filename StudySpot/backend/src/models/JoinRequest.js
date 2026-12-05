const mongoose = require('mongoose');

const joinRequestSchema = new mongoose.Schema(
  {
    groupId: { type: mongoose.Schema.Types.ObjectId, ref: 'Group', required: true },
    studentId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    status: { type: String, enum: ['PENDING', 'ACCEPTED', 'DECLINED'], default: 'PENDING' },
    reason: { type: String, default: '' }, // e.g. "Group is full"
  },
  { timestamps: true },
);

// Only one pending request per student and group.
joinRequestSchema.index({ groupId: 1, studentId: 1 }, { unique: true, partialFilterExpression: { status: 'PENDING' } });

module.exports = mongoose.model('JoinRequest', joinRequestSchema);
