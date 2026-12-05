const jwt = require('jsonwebtoken');
const config = require('../config');
const User = require('../models/User');
const { AppError } = require('./errors');

function createToken(user) {
  return jwt.sign({ sub: String(user._id) }, config.jwtSecret, { expiresIn: '30d' });
}

// Reads "Authorization: Bearer <token>" and puts the user in req.user.
async function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) throw new AppError(401, 'Please log in');
  let payload;
  try {
    payload = jwt.verify(token, config.jwtSecret);
  } catch {
    throw new AppError(401, 'Your session expired, please log in again');
  }
  const user = await User.findById(payload.sub);
  if (!user) throw new AppError(401, 'Account not found');
  req.user = user;
  next();
}

// Same as requireAuth, but guests (no token) are allowed too.
async function optionalAuth(req, res, next) {
  if (!req.headers.authorization) return next();
  return requireAuth(req, res, next);
}

// Usage: router.post('/', requireAuth, requireRole('OWNER'), handler)
function requireRole(role) {
  return (req, res, next) => {
    if (req.user.role !== role) throw new AppError(403, `Only ${role.toLowerCase()} accounts can do this`);
    next();
  };
}

module.exports = { createToken, requireAuth, optionalAuth, requireRole };
