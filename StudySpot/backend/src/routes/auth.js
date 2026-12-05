const express = require('express');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const { createToken, requireAuth } = require('../middleware/auth');
const { AppError } = require('../middleware/errors');
const { MIN_AGE, ageOn, parseBirthDate, AGE_ERROR } = require('../services/age');

const router = express.Router();
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

// POST /api/auth/register
router.post('/register', async (req, res) => {
  const { fullName, email, password, role, birthDate, specialty, level, city, phone } = req.body || {};
  if (!fullName || String(fullName).trim().length < 2) throw new AppError(400, 'Enter your full name');
  if (!email || !EMAIL_RE.test(email)) throw new AppError(400, 'Enter a valid email');
  if (!password || String(password).length < 8) throw new AppError(400, 'Password must have at least 8 characters');
  if (!['STUDENT', 'OWNER'].includes(role)) throw new AppError(400, 'Choose student or owner');
  const birth = parseBirthDate(birthDate);
  if (!birth) throw new AppError(400, 'Enter your birth date');
  if (ageOn(birth) < MIN_AGE) throw new AppError(400, AGE_ERROR);

  const exists = await User.findOne({ email: String(email).toLowerCase() });
  if (exists) throw new AppError(409, 'An account with this email already exists');

  const user = await User.create({
    fullName,
    email,
    passwordHash: await bcrypt.hash(String(password), 10),
    role,
    birthDate: birth,
    specialty,
    level,
    city,
    phone,
  });
  res.status(201).json({ token: createToken(user), user: user.toPrivate() });
});

// POST /api/auth/login
router.post('/login', async (req, res) => {
  const { email, password } = req.body || {};
  const user = await User.findOne({ email: String(email || '').toLowerCase() }).select('+passwordHash');
  const ok = user && (await bcrypt.compare(String(password || ''), user.passwordHash));
  if (!ok) throw new AppError(401, 'Wrong email or password');
  res.json({ token: createToken(user), user: user.toPrivate() });
});

// GET /api/auth/me
router.get('/me', requireAuth, (req, res) => {
  res.json({ user: req.user.toPrivate() });
});

module.exports = router;
