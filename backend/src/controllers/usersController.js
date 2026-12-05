const bcrypt = require('bcryptjs');
const User = require('../models/User');
const { AppError } = require('../middleware/errors');
const { MIN_AGE, ageOn, parseBirthDate, AGE_ERROR } = require('../services/age');
const { deleteAccount } = require('../services/deleteAccount');

async function updateProfile(req, res) {
  const editableFields = ['fullName', 'specialty', 'level', 'city', 'bio', 'phone'];
  for (const key of editableFields) {
    if (req.body[key] !== undefined) req.user[key] = req.body[key];
  }
  if (req.body.birthDate !== undefined) {
    const parsedBirthDate = parseBirthDate(req.body.birthDate);
    if (!parsedBirthDate) throw new AppError(400, 'Enter your birth date');
    if (ageOn(parsedBirthDate) < MIN_AGE) throw new AppError(400, AGE_ERROR);
    req.user.birthDate = parsedBirthDate;
  }
  await req.user.save();
  res.json({ user: req.user.toPrivate() });
}

async function deleteCurrentUser(req, res) {
  const user = await User.findById(req.user._id).select('+passwordHash');
  const hasValidPassword = await bcrypt.compare(
    String(req.body?.password || ''),
    user.passwordHash,
  );
  if (!hasValidPassword) throw new AppError(400, 'Wrong password');
  await deleteAccount(user);
  res.json({ deleted: true });
}

async function searchUsers(req, res) {
  const searchTerm = String(req.query.q || '').trim();
  if (searchTerm.length < 2) return res.json({ users: [] });

  const escapedSearchTerm = searchTerm.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const users = await User.find({
    role: 'STUDENT',
    _id: { $ne: req.user._id },
    fullName: { $regex: escapedSearchTerm, $options: 'i' },
  }).limit(20);
  res.json({ users: users.map((user) => user.toPublic()) });
}

async function getUserProfile(req, res) {
  const user = await User.findById(req.params.id);
  if (!user) throw new AppError(404, 'User not found');
  res.json({ user: user.toPublic() });
}

module.exports = {
  updateProfile,
  deleteCurrentUser,
  searchUsers,
  getUserProfile,
};
