const Group = require('../models/Group');
const JoinRequest = require('../models/JoinRequest');
const Conversation = require('../models/Conversation');
const Spot = require('../models/Spot');
const User = require('../models/User');
const { AppError } = require('../middleware/errors');
const { deleteGroup } = require('../services/deleteAccount');
const { GROUP_SPECIALTIES, GROUP_LEVELS } = require('../data/groupOptions');
const {
  nextSession,
  ageRange,
  matchScore,
  looksLikeLink,
  tunisLocalToInstant,
} = require('../services/groupHelpers');

const isMember = (group, user) =>
  group.memberIds.some((id) => String(id._id || id) === String(user._id));
const isAdmin = (group, user) =>
  String(group.creatorId._id || group.creatorId) === String(user._id);

function toGroup(group, members, user, extra = {}) {
  const member = isMember(group, user);
  const [lng, lat] = group.location?.coordinates || [];
  const next = tunisLocalToInstant(nextSession(group));
  return {
    id: String(group._id),
    name: group.name,
    specialty: group.specialty,
    level: group.level,
    description: group.description,
    meetingPlace: group.meetingPlace,
    isOnline: group.isOnline,
    spotId: group.spotId ? String(group.spotId) : null,
    lat: lat ?? null,
    lng: lng ?? null,
    days: group.days,
    startTime: group.startTime,
    endTime: group.endTime,
    nextSession: next ? next.toISOString() : null,
    maxMembers: group.maxMembers,
    memberCount: group.memberIds.length,
    members: members.map((user) => ({ id: String(user._id), fullName: user.fullName })),
    ageRange: ageRange(members),
    creatorId: String(group.creatorId._id || group.creatorId),
    isMember: member,
    isAdmin: isAdmin(group, user),
    match: matchScore(group, members, user),
    // Private details: members only
    whatsappLink: member ? group.whatsappLink : '',
    meetingLink: member && group.isOnline ? group.meetingPlace : '',
    ...extra,
  };
}

async function loadMembers(groups) {
  const memberIds = [...new Set(groups.flatMap((group) => group.memberIds.map(String)))];
  const members = await User.find({ _id: { $in: memberIds } });
  const membersById = new Map(members.map((member) => [String(member._id), member]));
  return (group) =>
    group.memberIds.map((memberId) => membersById.get(String(memberId))).filter(Boolean);
}

async function listGroups(req, res) {
  const { q, specialty, level, style, age, tab, lat, lng } = req.query;
  const filter = {};
  if (q) {
    const escapedQuery = String(q).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    filter.$or = ['name', 'specialty', 'description', 'meetingPlace'].map((field) => ({
      [field]: { $regex: escapedQuery, $options: 'i' },
    }));
  }
  const splitFilterValues = (value) => String(value).split(',').filter(Boolean);
  if (specialty) filter.specialty = { $in: splitFilterValues(specialty) };
  if (level) filter.level = { $in: splitFilterValues(level) };
  if (style === 'ONLINE' || tab === 'ONLINE') filter.isOnline = true;
  if (style === 'IN_PERSON') filter.isOnline = false;

  const groups = await Group.find(filter).sort({ createdAt: -1 }).limit(200);
  const membersOf = await loadMembers(groups);
  const myRequests = await JoinRequest.find({ studentId: req.user._id, status: 'PENDING' });
  const pending = new Set(myRequests.map((request) => String(request.groupId)));

  let result = groups.map((group) => {
    const extra = { myRequestStatus: pending.has(String(group._id)) ? 'PENDING' : null };
    if (lat && lng && group.location?.coordinates) {
      extra.distanceKm = distanceKm(
        Number(lat),
        Number(lng),
        group.location.coordinates[1],
        group.location.coordinates[0],
      );
    }
    return toGroup(group, membersOf(group), req.user, extra);
  });

  // Age range filter, e.g. "20-22" or "22+" (uses the members' ages)
  if (age) {
    const [min, max] = age.endsWith('+') ? [Number(age.slice(0, -1)), 200] : age.split('-').map(Number);
    result = result.filter((group) =>
      group.ageRange && group.ageRange.max >= min && group.ageRange.min <= max,
    );
  }

  if (tab === 'NEARBY') {
    result = result
      .filter((group) => group.distanceKm !== undefined)
      .sort((a, b) => a.distanceKm - b.distanceKm);
  } else if (tab === 'SOON') {
    const limit = Date.now() + 48 * 3600 * 1000;
    result = result
      .filter(
        (group) => group.nextSession && new Date(group.nextSession).getTime() <= limit,
      )
      .sort((a, b) => a.nextSession.localeCompare(b.nextSession));
  } else {
    // "For you": best match first
    result.sort((a, b) => (b.match || 0) - (a.match || 0));
  }
  res.json({ groups: result });
}

async function listMyGroups(req, res) {
  const joined = await Group.find({ memberIds: req.user._id });
  const requests = await JoinRequest.find({ studentId: req.user._id })
    .sort({ updatedAt: -1 })
    .limit(50)
    .populate('groupId');
  const managed = joined.filter((group) => isAdmin(group, req.user));
  const pendingCounts = await JoinRequest.aggregate([
    { $match: { groupId: { $in: managed.map((group) => group._id) }, status: 'PENDING' } },
    { $group: { _id: '$groupId', count: { $sum: 1 } } },
  ]);
  const countOf = new Map(pendingCounts.map((item) => [String(item._id), item.count]));

  const allGroups = [...joined, ...requests.map((request) => request.groupId).filter(Boolean)];
  const membersOf = await loadMembers(allGroups);
  res.json({
    joined: joined.map((group) => toGroup(group, membersOf(group), req.user)),
    requests: requests
      .filter((request) => request.groupId)
      .map((request) => ({
        id: String(request._id),
        status: request.status,
        reason: request.reason,
        sentAt: request.createdAt,
        answeredAt: request.status === 'PENDING' ? null : request.updatedAt,
        group: toGroup(request.groupId, membersOf(request.groupId), req.user),
      })),
    managed: managed.map((group) =>
      toGroup(group, membersOf(group), req.user, {
        pendingRequests: countOf.get(String(group._id)) || 0,
      }),
    ),
  });
}

async function getGroup(req, res) {
  const group = await Group.findById(req.params.id);
  if (!group) throw new AppError(404, 'Group not found');
  const membersOf = await loadMembers([group]);
  const myRequest = await JoinRequest.findOne({
    groupId: group._id,
    studentId: req.user._id,
  }).sort({ createdAt: -1 });
  let conversationId = null;
  if (isMember(group, req.user)) {
    const conversation = await Conversation.findOne({ type: 'GROUP', groupId: group._id });
    conversationId = conversation ? String(conversation._id) : null;
  }
  res.json({
    group: toGroup(group, membersOf(group), req.user, {
      myRequestStatus: myRequest ? myRequest.status : null,
      conversationId,
    }),
  });
}

async function readGroupForm(body) {
  const errors = {};
  const name = String(body.name || '').trim();
  if (!name) errors.name = 'Add a group name so others can find it.';
  if (!GROUP_SPECIALTIES.includes(body.specialty)) errors.specialty = 'Choose a specialty.';
  if (!GROUP_LEVELS.includes(body.level)) errors.level = 'Choose a level.';
  const meetingPlace = String(body.meetingPlace || '').trim();
  if (!meetingPlace) errors.meetingPlace = 'Add a library, café or an online link.';
  const days = Array.isArray(body.days) ? body.days.map(Number).filter((day) => day >= 0 && day <= 6) : [];
  if (!days.length) errors.days = 'Choose at least one day.';
  const timeRe = /^([01]\d|2[0-3]):[0-5]\d$/;
  if (!timeRe.test(body.startTime || '') || !timeRe.test(body.endTime || '')) {
    errors.time = 'Choose a start and end time.';
  } else if (body.endTime <= body.startTime) {
    errors.time = 'The end time must be after the start time.';
  }
  const maxMembers = Number(body.maxMembers);
  if (!Number.isInteger(maxMembers) || maxMembers < 2 || maxMembers > 50) {
    errors.maxMembers = 'Choose the maximum number of members.';
  }
  const whatsappLink = String(body.whatsappLink || '').trim();
  if (
    whatsappLink &&
    !/^https:\/\/(chat\.whatsapp\.com|wa\.me)\/\S+$/i.test(whatsappLink)
  ) {
    errors.whatsappLink =
      'Paste a WhatsApp group invite link (https://chat.whatsapp.com/...).';
  }

  let location;
  let spotId = null;
  if (body.spotId) {
    const spot = await Spot.findById(body.spotId);
    if (spot) {
      spotId = spot._id;
      location = spot.location?.coordinates ? spot.location : undefined;
    }
  }

  if (Object.keys(errors).length) {
    const err = new AppError(400, Object.values(errors)[0]);
    err.fields = errors;
    throw err;
  }
  return {
    name,
    specialty: body.specialty,
    level: body.level,
    description: String(body.description || '').trim(),
    meetingPlace,
    isOnline: looksLikeLink(meetingPlace),
    spotId,
    location,
    days: [...new Set(days)].sort(),
    startTime: body.startTime,
    endTime: body.endTime,
    maxMembers,
    whatsappLink,
  };
}

async function createGroup(req, res) {
  const data = await readGroupForm(req.body || {});
  const group = await Group.create({
    ...data,
    creatorId: req.user._id,
    memberIds: [req.user._id],
  });
  // Every group gets its own chat
  await Conversation.create({
    type: 'GROUP',
    groupId: group._id,
    memberIds: [req.user._id],
  });
  const membersOf = await loadMembers([group]);
  res.status(201).json({ group: toGroup(group, membersOf(group), req.user) });
}

async function updateGroup(req, res) {
  const group = await Group.findById(req.params.id);
  if (!group) throw new AppError(404, 'Group not found');
  if (!isAdmin(group, req.user)) {
    throw new AppError(403, 'Only the group admin can edit the group');
  }
  const data = await readGroupForm({
    ...group.toObject(),
    spotId: group.spotId,
    ...req.body,
  });
  if (data.maxMembers < group.memberIds.length) {
    throw new AppError(400, 'The group already has more members than that');
  }
  Object.assign(group, data);
  await group.save();
  const membersOf = await loadMembers([group]);
  res.json({ group: toGroup(group, membersOf(group), req.user) });
}

async function deleteStudyGroup(req, res) {
  const group = await Group.findById(req.params.id);
  if (!group) throw new AppError(404, 'Group not found');
  if (!isAdmin(group, req.user)) {
    throw new AppError(403, 'Only the group admin can delete the group');
  }
  await deleteGroup(group);
  res.json({ deleted: true });
}

async function leaveGroup(req, res) {
  const group = await Group.findById(req.params.id);
  if (!group) throw new AppError(404, 'Group not found');
  if (isAdmin(group, req.user)) {
    throw new AppError(400, 'The admin cannot leave. Delete the group instead.');
  }
  await Group.updateOne({ _id: group._id }, { $pull: { memberIds: req.user._id } });
  await Conversation.updateOne(
    { type: 'GROUP', groupId: group._id },
    { $pull: { memberIds: req.user._id } },
  );
  res.json({ left: true });
}

async function createJoinRequest(req, res) {
  const group = await Group.findById(req.params.id);
  if (!group) throw new AppError(404, 'Group not found');
  if (isMember(group, req.user)) throw new AppError(409, 'You are already a member');
  if (group.memberIds.length >= group.maxMembers) throw new AppError(409, 'This group is full');
  const existing = await JoinRequest.findOne({
    groupId: group._id,
    studentId: req.user._id,
    status: 'PENDING',
  });
  if (existing) throw new AppError(409, 'You already sent a request to this group');
  const request = await JoinRequest.create({ groupId: group._id, studentId: req.user._id });
  res.status(201).json({ request: { id: String(request._id), status: request.status } });
}

async function listJoinRequests(req, res) {
  const group = await Group.findById(req.params.id);
  if (!group) throw new AppError(404, 'Group not found');
  if (!isAdmin(group, req.user)) {
    throw new AppError(403, 'Only the group admin can see requests');
  }
  const requests = await JoinRequest.find({ groupId: group._id, status: 'PENDING' })
    .sort({ createdAt: 1 })
    .populate('studentId');
  res.json({
    groupName: group.name,
    requests: requests
      .filter((request) => request.studentId)
      .map((request) => ({
        id: String(request._id),
        sentAt: request.createdAt,
        student: request.studentId.toPublic(),
      })),
  });
}

async function respondToJoinRequest(req, res) {
  const { action } = req.params;
  if (!['accept', 'decline'].includes(action)) {
    throw new AppError(404, 'Unknown action');
  }
  const group = await Group.findById(req.params.id);
  if (!group) throw new AppError(404, 'Group not found');
  if (!isAdmin(group, req.user)) {
    throw new AppError(403, 'Only the group admin can answer requests');
  }
  const request = await JoinRequest.findOne({
    _id: req.params.requestId,
    groupId: group._id,
    status: 'PENDING',
  });
  if (!request) throw new AppError(404, 'Request not found or already answered');

  if (action === 'decline') {
    request.status = 'DECLINED';
    await request.save();
    return res.json({ status: 'DECLINED' });
  }

  // Add the student only if there is still a free place (one atomic update, safe if two admins click at once)
  const result = await Group.updateOne(
    {
      _id: group._id,
      memberIds: { $ne: request.studentId },
      $expr: { $lt: [{ $size: '$memberIds' }, '$maxMembers'] },
    },
    { $push: { memberIds: request.studentId } },
  );
  if (result.modifiedCount === 0) {
    request.status = 'DECLINED';
    request.reason = 'Group is full. Try similar groups.';
    await request.save();
    throw new AppError(409, 'The group is full');
  }
  request.status = 'ACCEPTED';
  await request.save();
  await Conversation.updateOne(
    { type: 'GROUP', groupId: group._id },
    { $addToSet: { memberIds: request.studentId } },
  );
  res.json({ status: 'ACCEPTED' });
}

function distanceKm(lat1, lng1, lat2, lng2) {
  const rad = (degrees) => (degrees * Math.PI) / 180;
  const a =
    Math.sin(rad(lat2 - lat1) / 2) ** 2 +
    Math.cos(rad(lat1)) *
      Math.cos(rad(lat2)) *
      Math.sin(rad(lng2 - lng1) / 2) ** 2;
  return Math.round(6371 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a)) * 10) / 10;
}

module.exports = {
  listGroups,
  listMyGroups,
  getGroup,
  createGroup,
  updateGroup,
  deleteStudyGroup,
  leaveGroup,
  createJoinRequest,
  listJoinRequests,
  respondToJoinRequest,
};
