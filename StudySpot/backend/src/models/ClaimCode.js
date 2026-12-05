const mongoose = require('mongoose');

// A one-time code sent to the email or phone found for a spot when someone claims it.
const claimCodeSchema = new mongoose.Schema({
  spotId: { type: mongoose.Schema.Types.ObjectId, ref: 'Spot', required: true },
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  codeHash: { type: String, required: true }, // we never store the code itself
  channel: { type: String, enum: ['EMAIL', 'PHONE'], required: true },
  attempts: { type: Number, default: 0 },
  expiresAt: { type: Date, required: true },
});

// MongoDB deletes expired codes by itself.
claimCodeSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 0 });
claimCodeSchema.index({ spotId: 1, userId: 1 });

module.exports = mongoose.model('ClaimCode', claimCodeSchema);
