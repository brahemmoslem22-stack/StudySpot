const mongoose = require('mongoose');

// One chat message. It can have text, a file/image, or both.
const messageSchema = new mongoose.Schema(
  {
    conversationId: { type: mongoose.Schema.Types.ObjectId, ref: 'Conversation', required: true },
    senderId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    text: { type: String, default: '', maxlength: 2000 },
    attachment: {
      kind: { type: String, enum: ['IMAGE', 'FILE'] },
      fileName: String, // saved file name inside the uploads folder (never sent to the app)
      originalName: String,
      mimeType: String,
      size: Number,
    },
  },
  { timestamps: true },
);

messageSchema.index({ conversationId: 1, createdAt: 1 });

module.exports = mongoose.model('Message', messageSchema);
