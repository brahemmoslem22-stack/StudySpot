const bcrypt = require('bcryptjs');
const User = require('../models/User');
const { createToken } = require('../middleware/auth');
const { AppError } = require('../middleware/errors');
const { MIN_AGE, ageOn, parseBirthDate, AGE_ERROR } = require('../services/age');

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

async function register(req, res) {
  const {
    fullName,
    email,
    password,
    role,
    birthDate,
    specialty,
    level,
    city,
    phone,
  } = req.body || {};

  if (!fullName || String(fullName).trim().length < 2) {
    throw new AppError(400, 'Enter your full name');
  }
  if (!email || !EMAIL_PATTERN.test(email)) {
    throw new AppError(400, 'Enter a valid email');
  }
  if (!password || String(password).length < 8) {
    throw new AppError(400, 'Password must have at least 8 characters');
  }
  if (!['STUDENT', 'OWNER'].includes(role)) {
    throw new AppError(400, 'Choose student or owner');
  }

  const parsedBirthDate = parseBirthDate(birthDate);
  if (!parsedBirthDate) {
    throw new AppError(400, 'Enter your birth date');
  }
  if (ageOn(parsedBirthDate) < MIN_AGE) {
    throw new AppError(400, AGE_ERROR);
  }

  const existingUser = await User.findOne({ email: String(email).toLowerCase() });
  if (existingUser) {
    throw new AppError(409, 'An account with this email already exists');
  }

  const user = await User.create({
    fullName,
    email,
    passwordHash: await bcrypt.hash(String(password), 10),
    role,
    birthDate: parsedBirthDate,
    specialty,
    level,
    city,
    phone,
  });
  res.status(201).json({ token: createToken(user), user: user.toPrivate() });
}

async function login(req, res) {
  const { email, password } = req.body || {};
  const user = await User.findOne({
    email: String(email || '').toLowerCase(),
  }).select('+passwordHash');
  const hasValidCredentials =
    user && (await bcrypt.compare(String(password || ''), user.passwordHash));
  if (!hasValidCredentials) {
    throw new AppError(401, 'Wrong email or password');
  }
  res.json({ token: createToken(user), user: user.toPrivate() });
}

function getCurrentUser(req, res) {
  res.json({ user: req.user.toPrivate() });
}

module.exports = { register, login, getCurrentUser };
