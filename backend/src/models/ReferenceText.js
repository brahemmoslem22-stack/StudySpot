const mongoose = require('mongoose');

// Text collected by the reference scraper from official programmes and past papers.
// The free document checker compares uploads with these texts.
const referenceTextSchema = new mongoose.Schema(
  {
    url: { type: String, required: true, unique: true },
    site: String,
    exam: String, // best guess, may be empty
    subject: String, // best guess, may be empty
    text: String, // cleaned text (first 50 000 characters)
    scrapedAt: { type: Date, default: Date.now },
  },
  { timestamps: true },
);

referenceTextSchema.index({ exam: 1, subject: 1 });

module.exports = mongoose.model('ReferenceText', referenceTextSchema);
