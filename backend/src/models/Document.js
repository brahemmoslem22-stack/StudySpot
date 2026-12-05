const mongoose = require('mongoose');

// A study document for a national exam. It is checked before anyone else can see it.
//   CHECKING → APPROVED (visible to everyone) or REJECTED (with the reasons)
const documentSchema = new mongoose.Schema(
  {
    title: { type: String, required: true, trim: true, maxlength: 150 },
    description: { type: String, default: '', maxlength: 1000 },
    exam: { type: String, required: true }, // e.g. "concours_ingenieurs"
    track: { type: String, required: true }, // e.g. "MP"
    year: { type: String, required: true }, // e.g. "Year 2"
    subject: { type: String, required: true }, // e.g. "maths"
    type: { type: String, enum: ['COURSE', 'TD', 'PAST_PAPER', 'CORRECTION'], required: true },
    sessionYear: { type: Number, min: 1990, max: 2100 }, // year of the exam session, for past papers and corrections

    uploaderId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    fileName: { type: String, select: false }, // saved file name (never sent to the app)
    originalName: String,
    mimeType: String,
    size: Number,
    sha256: { type: String, index: true }, // same file uploaded twice → rejected as duplicate
    textHash: { type: String, index: true }, // same text in a different file → rejected as duplicate

    status: { type: String, enum: ['CHECKING', 'APPROVED', 'REJECTED'], default: 'CHECKING' },
    check: {
      method: { type: String, enum: ['AI', 'REFERENCE', 'BASIC'] },
      confidence: Number,
      reasons: [String], // why it was rejected (or notes)
      checkedAt: Date,
    },
    downloadCount: { type: Number, default: 0 },
  },
  { timestamps: true },
);

documentSchema.index({ status: 1, exam: 1, track: 1, year: 1, subject: 1, type: 1 });
documentSchema.index({ title: 'text', description: 'text' });

module.exports = mongoose.model('Document', documentSchema);
