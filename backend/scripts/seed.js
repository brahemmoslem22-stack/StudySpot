// Fills an empty database with demo accounts, spots and groups so you can try the app
// before the scraper has run.   npm run seed
// All demo accounts use the password: password123
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const config = require('../src/config');
const User = require('../src/models/User');
const Spot = require('../src/models/Spot');
const Group = require('../src/models/Group');
const JoinRequest = require('../src/models/JoinRequest');
const Conversation = require('../src/models/Conversation');

const years = (n) => new Date(new Date().getFullYear() - n, 2, 15);

async function main() {
  await mongoose.connect(config.mongoUri);
  if (await User.exists({ email: 'yasmine@demo.tn' })) {
    console.log('Demo data already exists. Nothing to do.');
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

  const library = await Spot.create({
    name: 'Demo Library El Manar',
    type: 'LIBRARY',
    address: 'Campus El Manar',
    city: 'Tunis',
    location: { type: 'Point', coordinates: [10.1589, 36.8406] },
    email: 'library@example.com',
    openingHours: 'Mo-Sa 08:00-19:00',
    amenities: ['Wi-Fi', 'Air conditioning'],
    source: 'OWNER',
  });
  await Spot.create({
    name: 'Demo Coworking Lac 2',
    type: 'COWORKING',
    address: 'Rue du Lac Biwa',
    city: 'Tunis',
    location: { type: 'Point', coordinates: [10.2733, 36.8466] },
    email: 'hello@example.com',
    phone: '+216 70 000 000',
    openingHours: 'Mo-Fr 09:00-18:00',
    prices: [{ label: 'Open space desk', price: '15 TND / day' }],
    amenities: ['Wi-Fi', 'Meeting rooms', 'Hot drinks'],
    seatsTotal: 40,
    seatsAvailable: 12,
    source: 'OWNER',
  });

  async function group(data, creator, members) {
    const g = await Group.create({ ...data, creatorId: creator._id, memberIds: [creator._id, ...members.map((m) => m._id)] });
    await Conversation.create({ type: 'GROUP', groupId: g._id, memberIds: g.memberIds });
    return g;
  }
  await group({ name: 'Algo & Maths Night Crew', specialty: 'Prépa MP', level: 'Year 2', meetingPlace: 'El Manar library, Tunis', spotId: library._id, location: library.location, days: [1, 4], startTime: '18:00', endTime: '20:00', maxMembers: 8, description: 'We revise the national-exam programme together: weekly problem sets, oral quizzes and mock exams. Everyone brings one exercise to explain.' }, sami, [rami]);
  await group({ name: 'Anatomy Revision Squad', specialty: 'Medicine', level: 'Year 3', meetingPlace: 'Habib Thameur Library', days: [2, 5], startTime: '17:00', endTime: '19:00', maxMembers: 10, description: 'Anatomy flashcards and clinical cases.' }, maha, []);
  const se = await group({ name: 'Software Engineering Sprint', specialty: 'Engineering', level: 'Year 2', meetingPlace: 'Lac 2', days: [3, 6], startTime: '10:00', endTime: '12:00', maxMembers: 6, description: 'Projects, UML and algorithms.' }, yasmine, [rami]);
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
