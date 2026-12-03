const crypto = require('crypto');
const express = require('express');
const bcrypt = require('bcryptjs');
const Spot = require('../models/Spot');
const ClaimCode = require('../models/ClaimCode');
const { requireAuth, optionalAuth, requireRole } = require('../middleware/auth');
const { AppError } = require('../middleware/errors');
const { isOpenAt } = require('../services/openingHours');
const { sendEmail, sendSms, smsAvailable } = require('../services/notify');

const router = express.Router();

// Turns a spot from the database into the JSON the app receives.
function toSpot(spot, user) {
  const [lng, lat] = spot.location?.coordinates || [];
  let openNow = null;
  if (spot.status === 'OPEN') openNow = true;
  else if (spot.status === 'CLOSED') openNow = false;
  else openNow = isOpenAt(spot.openingHours);
  const isMine = Boolean(user && spot.ownerId && String(spot.ownerId) === String(user._id));
  return {
    id: String(spot._id),
    name: spot.name,
    type: spot.type,
    description: spot.description,
    address: spot.address,
    city: spot.city,
    lat: lat ?? null,
    lng: lng ?? null,
    phone: spot.phone,
    email: spot.email,
    website: spot.website,
    openingHours: spot.openingHours,
    prices: spot.prices,
    amenities: spot.amenities,
    photos: spot.photos,
    status: spot.status,
    openNow,
    seatsTotal: spot.seatsTotal,
    seatsAvailable: spot.seatsAvailable,
    source: spot.source,
    sourceUrl: spot.sourceUrl,
    hasOwner: Boolean(spot.ownerId),
    isMine,
    distanceKm: spot.distance !== undefined ? Math.round(spot.distance / 100) / 10 : null,
    updatedAt: spot.updatedAt,
  };
}

// GET /api/spots?q=&type=&city=&lat=&lng=&radiusKm=&openNow=true&hasSeats=true&amenity=Wi-Fi
// Guests can browse spots without an account.
router.get('/', optionalAuth, async (req, res) => {
  const { q, type, city, lat, lng, radiusKm, openNow, hasSeats, amenity } = req.query;
  const filter = { ...Spot.visibleFilter() };
  const and = [];
  if (q) {
    const safe = String(q).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    and.push({ $or: [{ name: { $regex: safe, $options: 'i' } }, { city: { $regex: safe, $options: 'i' } }, { address: { $regex: safe, $options: 'i' } }] });
  }
  if (type) filter.type = type;
  if (city) filter.city = { $regex: `^${String(city).replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}$`, $options: 'i' };
  if (hasSeats === 'true') filter.seatsAvailable = { $gt: 0 };
  if (amenity) filter.amenities = amenity;
  if (and.length) filter.$and = and;

  let spots;
  if (lat && lng) {
    // Sorted by distance from the student
    spots = await Spot.aggregate([
      {
        $geoNear: {
          near: { type: 'Point', coordinates: [Number(lng), Number(lat)] },
          distanceField: 'distance',
          maxDistance: Number(radiusKm || 50) * 1000,
          query: filter,
          spherical: true,
        },
      },
      { $limit: 200 },
    ]);
  } else {
    spots = await Spot.find(filter).sort({ name: 1 }).limit(200).lean();
  }

  let result = spots.map((s) => toSpot(s, req.user));
  if (openNow === 'true') result = result.filter((s) => s.openNow === true);
  res.json({ spots: result });
});

// GET /api/spots/mine  - the spots I own (owners only)
router.get('/mine', requireAuth, requireRole('OWNER'), async (req, res) => {
  const spots = await Spot.find({ ownerId: req.user._id }).sort({ name: 1 });
  res.json({ spots: spots.map((s) => toSpot(s, req.user)) });
});

// GET /api/spots/:id
router.get('/:id', optionalAuth, async (req, res) => {
  const spot = await Spot.findById(req.params.id);
  if (!spot) throw new AppError(404, 'Spot not found');
  const json = toSpot(spot, req.user);
  // Tell owners how they can claim this spot
  json.claimChannels = spot.ownerId ? [] : claimChannels(spot);
  res.json({ spot: json });
});

// ---------------------------------------------------------------------------
// Owners
// ---------------------------------------------------------------------------

const EDITABLE = ['name', 'type', 'description', 'address', 'city', 'phone', 'email', 'website', 'openingHours', 'prices', 'amenities', 'status', 'seatsTotal', 'seatsAvailable'];

function applyEdits(spot, body) {
  const changed = [];
  for (const key of EDITABLE) {
    if (body[key] === undefined) continue;
    spot[key] = body[key];
    changed.push(key);
  }
  if (body.lat !== undefined && body.lng !== undefined && body.lat !== null && body.lng !== null) {
    spot.location = { type: 'Point', coordinates: [Number(body.lng), Number(body.lat)] };
    changed.push('location');
  }
  if (spot.seatsTotal !== null && spot.seatsAvailable !== null && spot.seatsAvailable > spot.seatsTotal) {
    throw new AppError(400, 'Available seats cannot be more than total seats');
  }
  return changed;
}

// POST /api/spots  - an owner adds a spot that scraping didn't find
router.post('/', requireAuth, requireRole('OWNER'), async (req, res) => {
  if (!req.body.name) throw new AppError(400, 'Enter the name of the spot');
  const spot = new Spot({ source: 'OWNER', ownerId: req.user._id });
  applyEdits(spot, req.body);
  await spot.save();
  res.status(201).json({ spot: toSpot(spot, req.user) });
});

// PATCH /api/spots/:id  - the owner updates availability, hours, location...
router.patch('/:id', requireAuth, requireRole('OWNER'), async (req, res) => {
  const spot = await Spot.findById(req.params.id);
  if (!spot) throw new AppError(404, 'Spot not found');
  if (String(spot.ownerId) !== String(req.user._id)) throw new AppError(403, 'You can only edit your own spots');
  const changed = applyEdits(spot, req.body);
  // Remember what the owner changed so the next scrape keeps the owner's version
  spot.ownerEditedFields = [...new Set([...spot.ownerEditedFields, ...changed])];
  await spot.save();
  res.json({ spot: toSpot(spot, req.user) });
});

// ---------------------------------------------------------------------------
// Claiming a scraped spot: we send a code to the email/phone found by the scraper.
// Whoever can read that code controls the business contact, so they become the owner.
// ---------------------------------------------------------------------------

function maskEmail(email) {
  const [name, domain] = email.split('@');
  return `${name.slice(0, 2)}${'*'.repeat(Math.max(1, name.length - 2))}@${domain}`;
}
function maskPhone(phone) {
  const digits = phone.replace(/\s/g, '');
  return `${'*'.repeat(Math.max(0, digits.length - 3))}${digits.slice(-3)}`;
}

function claimChannels(spot) {
  const list = [];
  if (spot.email) list.push({ channel: 'EMAIL', destination: maskEmail(spot.email) });
  if (spot.phone && (smsAvailable() || process.env.NODE_ENV !== 'production')) list.push({ channel: 'PHONE', destination: maskPhone(spot.phone) });
  return list;
}

// POST /api/spots/:id/claim  { channel: 'EMAIL' | 'PHONE' }
router.post('/:id/claim', requireAuth, requireRole('OWNER'), async (req, res) => {
  const spot = await Spot.findById(req.params.id);
  if (!spot) throw new AppError(404, 'Spot not found');
  if (spot.ownerId) throw new AppError(409, 'This spot already has an owner');
  const channel = req.body.channel;
  const available = claimChannels(spot).map((c) => c.channel);
  if (!available.includes(channel)) throw new AppError(400, 'This contact method is not available for this spot');

  // Max 3 codes per hour for the same spot and user
  const recent = await ClaimCode.countDocuments({ spotId: spot._id, userId: req.user._id, expiresAt: { $gt: new Date(Date.now() - 50 * 60 * 1000) } });
  if (recent >= 3) throw new AppError(429, 'Too many codes asked. Try again in an hour.');

  const code = String(crypto.randomInt(100000, 1000000));
  await ClaimCode.create({
    spotId: spot._id,
    userId: req.user._id,
    channel,
    codeHash: await bcrypt.hash(code, 8),
    expiresAt: new Date(Date.now() + 10 * 60 * 1000),
  });

  const text = `Your Study Spot code to manage "${spot.name}" is ${code}. It expires in 10 minutes. If you didn't ask for it, ignore this message.`;
  if (channel === 'EMAIL') await sendEmail(spot.email, 'Your Study Spot code', text);
  else await sendSms(spot.phone, text);

  const destination = channel === 'EMAIL' ? maskEmail(spot.email) : maskPhone(spot.phone);
  res.json({ sent: true, destination });
});

// POST /api/spots/:id/claim/verify  { code: '123456' }
router.post('/:id/claim/verify', requireAuth, requireRole('OWNER'), async (req, res) => {
  const code = String(req.body.code || '').trim();
  const claim = await ClaimCode.findOne({ spotId: req.params.id, userId: req.user._id, expiresAt: { $gt: new Date() } }).sort({ expiresAt: -1 });
  if (!claim) throw new AppError(400, 'Code expired. Ask for a new one.');
  if (claim.attempts >= 5) throw new AppError(429, 'Too many wrong codes. Ask for a new one.');

  const ok = await bcrypt.compare(code, claim.codeHash);
  if (!ok) {
    claim.attempts += 1;
    await claim.save();
    throw new AppError(400, 'Wrong code');
  }

  // Only give the spot if nobody got it in the meantime
  const spot = await Spot.findOneAndUpdate({ _id: req.params.id, ownerId: null }, { $set: { ownerId: req.user._id } }, { returnDocument: 'after' });
  if (!spot) throw new AppError(409, 'This spot already has an owner');
  await ClaimCode.deleteMany({ spotId: spot._id });
  res.json({ spot: toSpot(spot, req.user) });
});

module.exports = router;
module.exports.toSpot = toSpot;
