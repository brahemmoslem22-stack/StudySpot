const mongoose = require('mongoose');

// A place to study: coworking space, café or library.
// Spots come from web scraping (source = OSM or WORKIN), from our checked list of
// real coworking spaces (source = CURATED, see src/data/coworkingSpaces.js) or are added by an owner.
const spotSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    type: { type: String, enum: ['COWORKING', 'CAFE', 'LIBRARY'], default: 'COWORKING' },
    description: { type: String, default: '' },
    address: { type: String, default: '' },
    city: { type: String, default: '' },
    // GeoJSON point: coordinates are [longitude, latitude]
    location: {
      type: { type: String, enum: ['Point'], default: undefined },
      coordinates: { type: [Number], default: undefined },
    },
    phone: { type: String, default: '' },
    email: { type: String, default: '' },
    website: { type: String, default: '' },
    openingHours: { type: String, default: '' }, // e.g. "Mon–Fri 9:00–18:00"
    prices: [{ label: String, price: String, _id: false }], // e.g. { label: 'Open space', price: '15 TND / day' }
    amenities: [String], // e.g. "Wi-Fi", "Air conditioning"
    photos: [String], // image URLs

    // Live availability, updated by the owner
    status: { type: String, enum: ['AUTO', 'OPEN', 'CLOSED'], default: 'AUTO' }, // AUTO = use opening hours
    seatsTotal: { type: Number, min: 0, default: null },
    seatsAvailable: { type: Number, min: 0, default: null },

    // Where the data came from
    source: { type: String, enum: ['OSM', 'WORKIN', 'CURATED', 'OWNER'], required: true },
    sourceId: { type: String }, // id on the source website, used to update instead of duplicating
    sourceUrl: { type: String, default: '' },
    lastScrapedAt: { type: Date },

    // The owner who proved they control this spot (code sent to the scraped email/phone)
    ownerId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
    // Fields the owner changed. A re-scrape never overwrites them ("the owner wins").
    ownerEditedFields: [String],
  },
  { timestamps: true },
);

spotSchema.index({ location: '2dsphere' });
spotSchema.index({ source: 1, sourceId: 1 }, { unique: true, partialFilterExpression: { sourceId: { $type: 'string' } } });
spotSchema.index({ name: 'text', city: 'text', address: 'text' });
spotSchema.index({ ownerId: 1 });

// A scraped spot with no email and no phone can't be claimed, so we don't show it.
spotSchema.statics.visibleFilter = function visibleFilter() {
  return { $or: [{ source: 'OWNER' }, { email: { $ne: '' } }, { phone: { $ne: '' } }] };
};

module.exports = mongoose.model('Spot', spotSchema);
