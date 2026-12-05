const express = require('express');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const { requireAuth } = require('../middleware/auth');
const { AppError } = require('../middleware/errors');
const { MIN_AGE, ageOn, parseBirthDate, AGE_ERROR } = require('../services/age');
const { deleteAccount } = require('../services/deleteAccount');

const router = express.Router();
router.use(requireAuth);

// PATCH /api/users/me  - edit my profile (role and email can't change here)
router.patch('/me', async (req, res) => {
  const allowed = ['fullName', 'specialty', 'level', 'city', 'bio', 'phone'];
  for (const key of allowed) {
    if (req.body[key] !== undefined) req.user[key] = req.body[key];
  }
  if (req.body.birthDate !== undefined) {
    const birth = parseBirthDate(req.body.birthDate);
    if (!birth) throw new AppError(400, 'Enter your birth date');
    if (ageOn(birth) < MIN_AGE) throw new AppError(400, AGE_ERROR);
    req.user.birthDate = birth;
  }
  await req.user.save();
  res.json({ user: req.user.toPrivate() });
});

// POST /api/users/me/delete  { password }  - delete my account for good
router.post('/me/delete', async (req, res) => {
  const me = await User.findById(req.user._id).select('+passwordHash');
  const ok = await bcrypt.compare(String(req.body?.password || ''), me.passwordHash);
  if (!ok) throw new AppError(400, 'Wrong password');
  await deleteAccount(me);
  res.json({ deleted: true });
});

// GET /api/users/search?q=lina  - find students to add as friends
router.get('/search', async (req, res) => {
  const q = String(req.query.q || '').trim();
  if (q.length < 2) return res.json({ users: [] });
  const safe = q.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const users = await User.find({ role: 'STUDENT', _id: { $ne: req.user._id }, fullName: { $regex: safe, $options: 'i' } }).limit(20);
  res.json({ users: users.map((u) => u.toPublic()) });
});

// GET /api/users/:id  - public profile
router.get('/:id', async (req, res) => {
  const user = await User.findById(req.params.id);
  if (!user) throw new AppError(404, 'User not found');
  res.json({ user: user.toPublic() });
});

module.exports = router;
