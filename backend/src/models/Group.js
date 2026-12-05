const mongoose = require('mongoose');

// A study group. The creator is the group admin: they accept or decline join requests.
const groupSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, maxlength: 80 },
    specialty: { type: String, required: true },
    level: { type: String, required: true },
    description: { type: String, default: '', maxlength: 1000 },

    // Meeting place: a library, café or an online link
    meetingPlace: { type: String, required: true, trim: true },
    isOnline: { type: Boolean, default: false }, // true when meetingPlace is a link
    spotId: { type: mongoose.Schema.Types.ObjectId, ref: 'Spot', default: null }, // optional spot from the app
    location: {
      type: { type: String, enum: ['Point'], default: undefined },
      coordinates: { type: [Number], default: undefined },
    },

    // Schedule: days of the week (0 = Sunday ... 6 = Saturday) and a time range
    days: [{ type: Number, min: 0, max: 6 }],
    startTime: { type: String, required: true }, // "18:00"
    endTime: { type: String, required: true }, // "20:00"

    maxMembers: { type: Number, required: true, min: 2, max: 50 },
    creatorId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, immutable: true },
    memberIds: [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],

    // Optional WhatsApp group link, shown to members only
    whatsappLink: { type: String, default: '' },
  },
  { timestamps: true },
);

groupSchema.index({ specialty: 1, level: 1 });
groupSchema.index({ memberIds: 1 });
groupSchema.index({ location: '2dsphere' });

module.exports = mongoose.model('Group', groupSchema);
