const mongoose = require('mongoose');

// Small key/value store, e.g. the date of the last scrape.
const settingSchema = new mongoose.Schema({
  key: { type: String, unique: true, required: true },
  value: mongoose.Schema.Types.Mixed,
});

settingSchema.statics.get = async function get(key) {
  const s = await this.findOne({ key });
  return s ? s.value : null;
};
settingSchema.statics.set = function set(key, value) {
  return this.updateOne({ key }, { $set: { value } }, { upsert: true });
};

module.exports = mongoose.model('Setting', settingSchema);
