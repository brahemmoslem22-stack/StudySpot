// Fills an empty database with demo accounts and groups, and adds the real coworking
// spaces, cafés and libraries from src/data/realSpots.js so you can try the app before
// the scraper has run.   npm run seed
// Safe to run again: the real spots are updated, the old fake demo spots are removed
// and demo groups are moved to real spots. Accounts are never touched.
// All demo accounts use the password: password123
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const config = require('../src/config');
const User = require('../src/models/User');
const Spot = require('../src/models/Spot');
const Group = require('../src/models/Group');
const JoinRequest = require('../src/models/JoinRequest');
const Conversation = require('../src/models/Conversation');
const REAL_SPOTS = require('../src/data/realSpots');

const HUB = 'The Hub Coworking Tunis'; // where the "Software Engineering Sprint" demo group meets
const LIBRARY = 'Bibliothèque nationale de Tunisie'; // where the "Algo & Maths Night Crew" demo group meets
// Fake spots from older versions of this script, and the real spot that replaces each one
const OLD_DEMO_SPOTS = { 'Demo Coworking Lac 2': HUB, 'Demo Library El Manar': LIBRARY };

const years = (n) => new Date(new Date().getFullYear() - n, 2, 15);

/** Adds or updates the real spots. Returns them by name. */
async function syncRealSpots() {
  const byName = {};
  for (const c of REAL_SPOTS) {
    if (!c.email && !c.phone) continue; // a space nobody can contact is not listed
    const data = {
      name: c.name,
      type: c.type || 'COWORKING',
      description: c.description || '',
      address: c.address,
      city: c.city || 'Tunis',
      location: { type: 'Point', coordinates: c.coordinates },
      phone: c.phone || '',
      email: c.email || '',
      website: c.website || '',
      openingHours: c.openingHours || '',
      prices: c.prices || [],
      amenities: c.amenities || [],
      sourceUrl: c.website || '',
    };
    const sourceId = c.name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
    let spot = await Spot.findOne({ source: 'CURATED', sourceId });
    if (!spot) spot = await Spot.findOne({ type: data.type, city: new RegExp(`^${data.city}$`, 'i'), name: c.name }); // already found by the scraper
    if (!spot) spot = new Spot({ source: 'CURATED', sourceId });
    for (const [field, value] of Object.entries(data)) {
      if (!spot.ownerEditedFields.includes(field)) spot[field] = value; // the owner wins
    }
    await spot.save();
    byName[c.name] = spot;
  }
  return byName;
}

/** Removes the old fake spots and moves demo groups that used them to real spots. */
async function replaceOldDemoSpots(spots) {
  const yasmine = await User.findOne({ email: 'yasmine@demo.tn' });
  const sami = await User.findOne({ email: 'sami@demo.tn' });
  const meetAt = (spot) => ({ spotId: spot._id, location: spot.location, meetingPlace: spot.name === HUB ? `${HUB}, Les Berges du Lac` : spot.name });
  // Groups from older seeds that only had a text place
  if (yasmine) await Group.updateMany({ creatorId: yasmine._id, name: 'Software Engineering Sprint', spotId: null, meetingPlace: 'Lac 2' }, meetAt(spots[HUB]));
  for (const [oldName, newName] of Object.entries(OLD_DEMO_SPOTS)) {
    const old = await Spot.findOne({ name: oldName, source: 'OWNER' });
    if (!old) continue;
    await Group.updateMany({ spotId: old._id }, meetAt(spots[newName]));
    await old.deleteOne();
    console.log(`Removed the demo spot "${oldName}".`);
  }
  if (sami) await Group.updateMany({ creatorId: sami._id, name: 'Algo & Maths Night Crew', meetingPlace: 'El Manar library, Tunis' }, meetAt(spots[LIBRARY]));
}

async function main() {
  await mongoose.connect(config.mongoUri);
  const spots = await syncRealSpots();
  console.log(`${Object.keys(spots).length} real spots are up to date.`);
  const hub = spots[HUB];
  const library = spots[LIBRARY];
  await replaceOldDemoSpots(spots);

  if (await User.exists({ email: 'yasmine@demo.tn' })) {
    console.log('Demo accounts already exist. Nothing else to do.');
    return;
  }
  const passwordHash = await bcrypt.hash('password123', 10);
  const mk = (fullName, email, extra) => User.create({ fullName, email, passwordHash, role: 'STUDENT', city: 'Tunis', ...extra });

  const yasmine = await mk('Yasmine Ben Ali', 'yasmine@demo.tn', { specialty: 'Prépa MP', level: 'Year 2', birthDate: years(20) });
  const sami = await mk('Sami Karoui', 'sami@demo.tn', { specialty: 'Prépa MP', level: 'Year 2', birthDate: years(19) });
  const maha = await mk('Maha Ayari', 'maha@demo.tn', { specialty: 'Medicine', level: 'Year 3', birthDate: years(21) });
  const rami = await mk('Rami Trabelsi', 'rami@demo.tn', { specialty: 'Engineering', level: 'Year 2', birthDate: years(21) });
  const lina = await mk('Lina Mansour', 'lina@demo.tn', { specialty: 'Engineering', level: 'Year 2', birthDate: years(20) });
  const karim = await mk('Karim Ben Salah', 'karim@demo.tn', { specialty: 'Engineering', level: 'Year 2', birthDate: years(21) });
  await User.create({ fullName: 'Demo Owner', email: 'owner@demo.tn', passwordHash, role: 'OWNER', phone: '+216 20 000 000', birthDate: years(35) });

  async function group(data, creator, members) {
    const g = await Group.create({ ...data, creatorId: creator._id, memberIds: [creator._id, ...members.map((m) => m._id)] });
    await Conversation.create({ type: 'GROUP', groupId: g._id, memberIds: g.memberIds });
    return g;
  }
  await group({ name: 'Algo & Maths Night Crew', specialty: 'Prépa MP', level: 'Year 2', meetingPlace: library.name, spotId: library._id, location: library.location, days: [1, 4], startTime: '18:00', endTime: '20:00', maxMembers: 8, description: 'We revise the national-exam programme together: weekly problem sets, oral quizzes and mock exams. Everyone brings one exercise to explain.' }, sami, [rami]);
  await group({ name: 'Anatomy Revision Squad', specialty: 'Medicine', level: 'Year 3', meetingPlace: 'Habib Thameur Library', days: [2, 5], startTime: '17:00', endTime: '19:00', maxMembers: 10, description: 'Anatomy flashcards and clinical cases.' }, maha, []);
  const se = await group({ name: 'Software Engineering Sprint', specialty: 'Engineering', level: 'Year 2', meetingPlace: `${hub.name}, Les Berges du Lac`, spotId: hub._id, location: hub.location, days: [3, 6], startTime: '10:00', endTime: '12:00', maxMembers: 6, description: 'Projects, UML and algorithms.' }, yasmine, [rami]);
  await group({ name: 'Business Stats Study Club', specialty: 'Business', level: 'Year 1', meetingPlace: 'https://meet.google.com/abc-defg-hij', isOnline: true, days: [0], startTime: '20:00', endTime: '21:30', maxMembers: 4, description: 'Statistics exercises online.' }, karim, []);
  await JoinRequest.create({ groupId: se._id, studentId: lina._id });
  await JoinRequest.create({ groupId: se._id, studentId: karim._id });

  console.log('Demo data created. Log in with yasmine@demo.tn / password123 (student) or owner@demo.tn / password123 (owner).');
}

main()
  .catch((e) => {
    console.error(e);
    process.exitCode = 1;
  })
  .finally(() => mongoose.disconnect());
