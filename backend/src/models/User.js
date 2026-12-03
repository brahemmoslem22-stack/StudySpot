const mongoose = require('mongoose');

// A person using the app. The role is chosen at sign-up and never changes:
//  - STUDENT: spots, groups, chat, friends, documents
//  - OWNER:   claims and manages coworking spaces / cafés
const userSchema = new mongoose.Schema(
  {
    fullName: { type: String, required: true, trim: true, maxlength: 100 },
    email: { type: String, required: true, unique: true, lowercase: true, trim: true },
    passwordHash: { type: String, required: true, select: false },
    role: { type: String, enum: ['STUDENT', 'OWNER'], required: true, immutable: true },

    // Student profile (used for group matching)
    birthDate: { type: Date },
    specialty: { type: String, trim: true }, // e.g. "Prépa MP"
    level: { type: String, trim: true }, // e.g. "Year 2"
    city: { type: String, trim: true },
    bio: { type: String, trim: true, maxlength: 500, default: '' },

    // Owner profile
    phone: { type: String, trim: true },
  },
  { timestamps: true },
);

userSchema.index({ fullName: 'text' });

// Age in years, or null when the birth date is unknown.
userSchema.methods.age = function age() {
  if (!this.birthDate) return null;
  const diff = Date.now() - this.birthDate.getTime();
  return Math.floor(diff / (365.25 * 24 * 3600 * 1000));
};

// What other people may see about a user. Never send the password hash or email.
userSchema.methods.toPublic = function toPublic() {
  return {
    id: String(this._id),
    fullName: this.fullName,
    role: this.role,
    specialty: this.specialty || null,
    level: this.level || null,
    age: this.age(),
    city: this.city || null,
    bio: this.bio || '',
  };
};

// What the user sees about themselves.
userSchema.methods.toPrivate = function toPrivate() {
  return {
    ...this.toPublic(),
    email: this.email,
    birthDate: this.birthDate || null,
    phone: this.phone || null,
  };
};

module.exports = mongoose.model('User', userSchema);
