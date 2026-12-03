const express = require('express');
const FriendRequest = require('../models/FriendRequest');
const User = require('../models/User');
const { requireAuth, requireRole } = require('../middleware/auth');
const { AppError } = require('../middleware/errors');

const router = express.Router();
router.use(requireAuth, requireRole('STUDENT'));

/** Ids of my friends (accepted requests in either direction). */
async function friendIdsOf(userId) {
  const accepted = await FriendRequest.find({ status: 'ACCEPTED', $or: [{ senderId: userId }, { receiverId: userId }] });
  return accepted.map((r) => (String(r.senderId) === String(userId) ? r.receiverId : r.senderId));
}

// GET /api/friends  - my friends + requests I received + requests I sent
router.get('/', async (req, res) => {
  const friendIds = await friendIdsOf(req.user._id);
  const friends = await User.find({ _id: { $in: friendIds } }).sort({ fullName: 1 });
  const received = await FriendRequest.find({ receiverId: req.user._id, status: 'PENDING' }).populate('senderId');
  const sent = await FriendRequest.find({ senderId: req.user._id, status: 'PENDING' }).populate('receiverId');
  res.json({
    friends: friends.map((u) => u.toPublic()),
    received: received.filter((r) => r.senderId).map((r) => ({ id: String(r._id), user: r.senderId.toPublic(), sentAt: r.createdAt })),
    sent: sent.filter((r) => r.receiverId).map((r) => ({ id: String(r._id), user: r.receiverId.toPublic(), sentAt: r.createdAt })),
  });
});

// POST /api/friends/requests  { userId }
router.post('/requests', async (req, res) => {
  const other = await User.findById(req.body.userId);
  if (!other || other.role !== 'STUDENT') throw new AppError(404, 'Student not found');
  if (String(other._id) === String(req.user._id)) throw new AppError(400, 'You cannot add yourself');
  const pairKey = FriendRequest.pairKeyOf(req.user._id, other._id);
  const existing = await FriendRequest.findOne({ pairKey, status: { $in: ['PENDING', 'ACCEPTED'] } });
  if (existing) throw new AppError(409, existing.status === 'ACCEPTED' ? 'You are already friends' : 'A request is already waiting');
  const request = await FriendRequest.create({ senderId: req.user._id, receiverId: other._id, pairKey });
  res.status(201).json({ request: { id: String(request._id), status: request.status } });
});

// POST /api/friends/requests/:id/accept   or   /decline   (only the receiver)
router.post('/requests/:id/:action', async (req, res) => {
  const { action } = req.params;
  if (!['accept', 'decline'].includes(action)) throw new AppError(404, 'Unknown action');
  const request = await FriendRequest.findOne({ _id: req.params.id, receiverId: req.user._id, status: 'PENDING' });
  if (!request) throw new AppError(404, 'Request not found');
  request.status = action === 'accept' ? 'ACCEPTED' : 'DECLINED';
  await request.save();
  res.json({ status: request.status });
});

// DELETE /api/friends/:userId  - remove a friend
router.delete('/:userId', async (req, res) => {
  const pairKey = FriendRequest.pairKeyOf(req.user._id, req.params.userId);
  await FriendRequest.deleteOne({ pairKey, status: 'ACCEPTED' });
  res.json({ removed: true });
});

module.exports = router;
module.exports.friendIdsOf = friendIdsOf;
