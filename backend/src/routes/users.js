const express = require('express');
const User = require('../models/User');
const { requireAuth } = require('../middleware/auth');
const { AppError } = require('../middleware/errors');

const router = express.Router();
router.use(requireAuth);

// PATCH /api/users/me  - edit my profile (role and email can't change here)
router.patch('/me', async (req, res) => {
  const allowed = ['fullName', 'birthDate', 'specialty', 'level', 'city', 'bio', 'phone'];
  for (const key of allowed) {
    if (req.body[key] !== undefined) req.user[key] = key === 'birthDate' && req.body[key] ? new Date(req.body[key]) : req.body[key];
  }
  await req.user.save();
  res.json({ user: req.user.toPrivate() });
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
