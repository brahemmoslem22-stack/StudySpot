const FriendRequest = require('../models/FriendRequest');
const User = require('../models/User');
const { AppError } = require('../middleware/errors');

/** Ids of my friends (accepted requests in either direction). */
async function friendIdsOf(userId) {
  const acceptedRequests = await FriendRequest.find({
    status: 'ACCEPTED',
    $or: [{ senderId: userId }, { receiverId: userId }],
  });
  return acceptedRequests.map((request) =>
    String(request.senderId) === String(userId) ? request.receiverId : request.senderId,
  );
}

async function getFriends(req, res) {
  const friendIds = await friendIdsOf(req.user._id);
  const friends = await User.find({ _id: { $in: friendIds } }).sort({ fullName: 1 });
  const received = await FriendRequest.find({
    receiverId: req.user._id,
    status: 'PENDING',
  }).populate('senderId');
  const sent = await FriendRequest.find({
    senderId: req.user._id,
    status: 'PENDING',
  }).populate('receiverId');
  res.json({
    friends: friends.map((user) => user.toPublic()),
    received: received
      .filter((request) => request.senderId)
      .map((request) => ({
        id: String(request._id),
        user: request.senderId.toPublic(),
        sentAt: request.createdAt,
      })),
    sent: sent
      .filter((request) => request.receiverId)
      .map((request) => ({
        id: String(request._id),
        user: request.receiverId.toPublic(),
        sentAt: request.createdAt,
      })),
  });
}

async function sendFriendRequest(req, res) {
  const requestedUser = await User.findById(req.body.userId);
  if (!requestedUser || requestedUser.role !== 'STUDENT') {
    throw new AppError(404, 'Student not found');
  }
  if (String(requestedUser._id) === String(req.user._id)) {
    throw new AppError(400, 'You cannot add yourself');
  }

  const pairKey = FriendRequest.pairKeyOf(req.user._id, requestedUser._id);
  const existing = await FriendRequest.findOne({
    pairKey,
    status: { $in: ['PENDING', 'ACCEPTED'] },
  });
  if (existing) {
    throw new AppError(
      409,
      existing.status === 'ACCEPTED'
        ? 'You are already friends'
        : 'A request is already waiting',
    );
  }

  const request = await FriendRequest.create({
    senderId: req.user._id,
    receiverId: requestedUser._id,
    pairKey,
  });
  res.status(201).json({ request: { id: String(request._id), status: request.status } });
}

async function respondToFriendRequest(req, res) {
  const { action } = req.params;
  if (!['accept', 'decline'].includes(action)) {
    throw new AppError(404, 'Unknown action');
  }
  const request = await FriendRequest.findOne({
    _id: req.params.id,
    receiverId: req.user._id,
    status: 'PENDING',
  });
  if (!request) throw new AppError(404, 'Request not found');
  request.status = action === 'accept' ? 'ACCEPTED' : 'DECLINED';
  await request.save();
  res.json({ status: request.status });
}

async function removeFriend(req, res) {
  const pairKey = FriendRequest.pairKeyOf(req.user._id, req.params.userId);
  await FriendRequest.deleteOne({ pairKey, status: 'ACCEPTED' });
  res.json({ removed: true });
}

module.exports = {
  friendIdsOf,
  getFriends,
  sendFriendRequest,
  respondToFriendRequest,
  removeFriend,
};
