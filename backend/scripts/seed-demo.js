// Adds extra demo data on top of `npm run seed`:   npm run seed:demo
//  1. Students: yasmine@demo.tn (found, or created if missing) and moslem.brahem@supcom.tn
//  2. Yasmine and Moslem become friends (they see each other in their friends list)
//  3. Owner: ranim.yahyaoui@supcom.ucar.tn, and two coworking spaces listed with her email and a demo phone.
//     The spaces have no owner yet: Ranim opens one and taps "This is my spot" to claim it
//     with the code sent to her email (printed in the server console when SMTP is not set).
//  4. Three approved study documents, with a real PDF file each so they can be downloaded
// npm run demo:reset does the same and frees the two demo coworking spaces again.
// Safe to run again: nothing is created twice, existing passwords are never changed and
// fields an owner edited in the app are kept ("the owner wins").
// New accounts use the same demo password as `npm run seed`: password123
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const config = require('../src/config');
const User = require('../src/models/User');
const Spot = require('../src/models/Spot');
const Document = require('../src/models/Document');
const FriendRequest = require('../src/models/FriendRequest');
const Group = require('../src/models/Group');
const ClaimCode = require('../src/models/ClaimCode');
const { checkDocumentCategory } = require('../src/data/exams');
const { filePath } = require('../src/middleware/upload');

const DEFAULT_PASSWORD = 'password123';
// npm run demo:reset: the two demo coworking spaces lose their owner, to show the claim again
const RESET = process.argv.includes('--reset');
const RANIM_EMAIL = 'ranim.yahyaoui@supcom.ucar.tn';
// Ranim's address in older versions of this script: her account is moved to the new one.
const OLD_RANIM_EMAIL = 'ranim.yahyaoui@supcom.tn';
const RANIM_PHONE = '+216 53 090 039'; // 53090039, written like the other Tunisian numbers in the app
// Phone shown on the two demo coworking spaces (contact info only: claim codes go by email)
const DEMO_SPOT_PHONE = '+216 70 000 039';

const years = (n) => new Date(new Date().getFullYear() - n, 2, 15);
const log = (message) => console.log(`✔ ${message}`);

/** Finds a user by email, or creates them. An existing account is left as it is. */
async function findOrCreateUser(data, passwordHash) {
  const existing = await User.findOne({ email: data.email });
  if (existing) {
    log(`User ${data.email} already exists (${existing.role}), kept as it is.`);
    return existing;
  }
  const user = await User.create({ ...data, passwordHash });
  log(`User ${data.email} created (${data.role}).`);
  return user;
}

/** Makes two students friends. Same as one sending a request and the other accepting it. */
async function makeFriends(a, b) {
  const pairKey = FriendRequest.pairKeyOf(a._id, b._id);
  const active = await FriendRequest.findOne({ pairKey, status: { $in: ['PENDING', 'ACCEPTED'] } });
  if (active?.status === 'ACCEPTED') {
    log(`${a.fullName} and ${b.fullName} are already friends.`);
    return;
  }
  if (active) {
    active.status = 'ACCEPTED';
    await active.save();
    log(`The waiting friend request between ${a.fullName} and ${b.fullName} was accepted.`);
    return;
  }
  await FriendRequest.create({ senderId: a._id, receiverId: b._id, pairKey, status: 'ACCEPTED' });
  log(`${a.fullName} and ${b.fullName} are now friends.`);
}

/**
 * Adds or updates a coworking space that an owner can claim with "This is my spot".
 * The space is listed without an owner. Once someone has claimed it in the app, their
 * ownership and the fields they edited are kept ("the owner wins"), unless the script
 * runs with --reset (npm run demo:reset): then the space is waiting to be claimed again,
 * ready to show "This is my spot" in a demo.
 * Copies made by older versions of this script were given to an owner (source OWNER,
 * shown as "Added by the owner"): they are turned into the claimable space.
 */
async function upsertClaimableSpot(data) {
  const sourceId = `demo-${data.name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '')}`;
  let spot = await Spot.findOne({ source: 'CURATED', sourceId });
  const oldCopies = await Spot.find({ source: 'OWNER', name: data.name });
  if (!spot && oldCopies.length) {
    spot = oldCopies.shift();
    spot.source = 'CURATED';
    spot.sourceId = sourceId;
    spot.ownerId = null;
    spot.ownerEditedFields = [];
    log(`Coworking space "${data.name}" is no longer "Added by the owner": it can be claimed with "This is my spot".`);
  }
  for (const copy of oldCopies) {
    await Group.updateMany({ spotId: copy._id }, { $set: { spotId: spot._id } });
    await copy.deleteOne();
    log(`Removed an old copy of "${data.name}".`);
  }
  if (spot && RESET && spot.ownerId) {
    spot.ownerId = null;
    spot.ownerEditedFields = [];
    log(`Coworking space "${data.name}" has no owner again (--reset).`);
  }
  const isNew = !spot;
  if (isNew) spot = new Spot({ source: 'CURATED', sourceId });
  for (const [field, value] of Object.entries(data)) {
    if (!spot.ownerEditedFields.includes(field)) spot[field] = value;
  }
  await spot.save();
  if (RESET) await ClaimCode.deleteMany({ spotId: spot._id });
  const state = spot.ownerId ? 'already claimed, owner kept. Run "npm run demo:reset" to free it' : 'waiting to be claimed with "This is my spot"';
  log(`Coworking space "${data.name}" ${isNew ? 'created' : 'is up to date'} (${state}).`);
  return spot;
}

/** Escapes text for a PDF string. Accents are removed because the base PDF fonts only know ASCII well. */
function pdfText(text) {
  return text
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/[^\x20-\x7e]/g, '-')
    .replace(/([\\()])/g, '\\$1');
}

/** Builds a small one-page PDF with a title and some lines of text. */
function buildPdf(title, lines) {
  const content = [
    'BT',
    '/F1 18 Tf 50 790 Td',
    `(${pdfText(title)}) Tj`,
    '/F1 11 Tf 0 -30 Td 15 TL',
    ...lines.map((line) => `(${pdfText(line)}) '`),
    'ET',
  ].join('\n');
  const objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    `<< /Length ${Buffer.byteLength(content)} >>\nstream\n${content}\nendstream`,
  ];
  let pdf = '%PDF-1.4\n';
  const offsets = objects.map((object, i) => {
    const offset = Buffer.byteLength(pdf);
    pdf += `${i + 1} 0 obj\n${object}\nendobj\n`;
    return offset;
  });
  const xref = Buffer.byteLength(pdf);
  pdf += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  pdf += offsets.map((offset) => `${String(offset).padStart(10, '0')} 00000 n \n`).join('');
  pdf += `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${xref}\n%%EOF\n`;
  return Buffer.from(pdf);
}

/** Adds an approved document with its PDF file. Uses the uploader + title to find it again. */
async function upsertDocument(uploader, { fileName, pages, ...data }) {
  const problem = checkDocumentCategory(data);
  if (problem) throw new Error(`Document "${data.title}": ${problem}`);

  const buffer = buildPdf(data.title, pages);
  fs.mkdirSync(config.uploadDir, { recursive: true });
  fs.writeFileSync(filePath(fileName), buffer); // same content every run, so rewriting is harmless
  const file = {
    fileName,
    originalName: fileName,
    mimeType: 'application/pdf',
    size: buffer.length,
    sha256: crypto.createHash('sha256').update(buffer).digest('hex'),
  };

  const existing = await Document.findOne({ uploaderId: uploader._id, title: data.title });
  if (existing) {
    await Document.updateOne({ _id: existing._id }, file);
    log(`Document "${data.title}" already exists, file checked.`);
    return existing;
  }
  const document = await Document.create({
    ...data,
    ...file,
    uploaderId: uploader._id,
    status: 'APPROVED',
    check: { method: 'BASIC', confidence: 1, reasons: ['Demo document added by the seed script'], checkedAt: new Date() },
  });
  log(`Document "${data.title}" created (${data.type}, ${data.subject}).`);
  return document;
}

async function main() {
  await mongoose.connect(config.mongoUri);
  log(`Connected to MongoDB (${mongoose.connection.name}).`);
  const passwordHash = await bcrypt.hash(DEFAULT_PASSWORD, 10);

  // 1. Students and friendship
  console.log('\n— Students and friends —');
  const yasmine = await findOrCreateUser({ fullName: 'Yasmine Ben Ali', email: 'yasmine@demo.tn', role: 'STUDENT', city: 'Tunis', specialty: 'Prépa MP', level: 'Year 2', birthDate: years(20) }, passwordHash);
  const moslem = await findOrCreateUser({ fullName: 'Moslem Brahem', email: 'moslem.brahem@supcom.tn', role: 'STUDENT', city: 'Ariana', specialty: 'Engineering', level: 'Year 2', birthDate: years(22), bio: 'Engineering student at SUP\'COM.' }, passwordHash);
  if (yasmine.role !== 'STUDENT' || moslem.role !== 'STUDENT') throw new Error('Only students can be friends: check the roles of yasmine@demo.tn and moslem.brahem@supcom.tn');
  await makeFriends(yasmine, moslem);

  // 2. Owner and coworking spaces
  console.log('\n— Owner and coworking spaces to claim —');
  if (!(await User.exists({ email: RANIM_EMAIL }))) {
    const moved = await User.findOneAndUpdate({ email: OLD_RANIM_EMAIL }, { $set: { email: RANIM_EMAIL } });
    if (moved) log(`Ranim's account moved from ${OLD_RANIM_EMAIL} to ${RANIM_EMAIL} (same password).`);
  }
  const ranim = await findOrCreateUser({ fullName: 'Ranim Yahyaoui', email: RANIM_EMAIL, role: 'OWNER', phone: RANIM_PHONE, birthDate: years(28) }, passwordHash);
  if (ranim.role !== 'OWNER') throw new Error(`${RANIM_EMAIL} exists but is not an owner account`);
  const contact = { email: RANIM_EMAIL, phone: DEMO_SPOT_PHONE };
  await upsertClaimableSpot({
    name: 'El Ghazala Cowork Hub',
    type: 'COWORKING',
    description: 'Quiet coworking space next to the El Ghazala technology park, popular with engineering students: open space, meeting room for group work and fast Wi-Fi.',
    address: 'Pôle Technologique El Ghazala, 2083 Ariana',
    city: 'Ariana',
    location: { type: 'Point', coordinates: [10.1866, 36.8945] },
    ...contact,
    openingHours: 'Mo-Fr 08:00-20:00; Sa 09:00-17:00',
    prices: [
      { label: 'Open space desk', price: '10 TND / day' },
      { label: 'Open space desk', price: '120 TND / month' },
      { label: 'Meeting room', price: '25 TND / hour' },
    ],
    amenities: ['Wi-Fi', 'Meeting rooms', 'Air conditioning', 'Coffee', 'Printer'],
    status: 'AUTO',
    seatsTotal: 40,
    seatsAvailable: 40,
  });
  await upsertClaimableSpot({
    name: 'Ariana Study Lab',
    type: 'COWORKING',
    description: 'Coworking and study space in the centre of Ariana with silent rooms for revision and a whiteboard room for study groups.',
    address: 'Avenue Habib Bourguiba, 2080 Ariana',
    city: 'Ariana',
    location: { type: 'Point', coordinates: [10.1956, 36.8625] },
    ...contact,
    openingHours: 'Mo-Sa 09:00-22:00',
    prices: [
      { label: 'Silent room', price: '8 TND / day' },
      { label: 'Group room (6 people)', price: '30 TND / 2 hours' },
    ],
    amenities: ['Wi-Fi', 'Silent area', 'Whiteboard', 'Air conditioning'],
    status: 'AUTO',
    seatsTotal: 25,
    seatsAvailable: 25,
  });

  // 3. Documents
  console.log('\n— Documents —');
  await upsertDocument(moslem, {
    title: 'Analyse : séries numériques et convergence',
    description: 'Cours complet sur les séries numériques : critères de convergence (comparaison, d\'Alembert, Cauchy), séries alternées et exercices corrigés type concours.',
    exam: 'concours_ingenieurs', track: 'MP', year: 'Year 2', subject: 'maths', type: 'COURSE',
    fileName: 'seed-maths-series-numeriques.pdf',
    pages: [
      'Prepa MP - Year 2 - Mathematiques',
      '',
      '1. Definition : une serie de terme general u_n converge si la suite des sommes partielles converge.',
      '2. Theoreme de comparaison pour les series a termes positifs.',
      '3. Regle de d\'Alembert : si u_(n+1)/u_n tend vers l < 1, la serie converge.',
      '4. Critere special des series alternees.',
      '',
      'Exercice : etudier la convergence de la serie de terme general 1/(n ln n).',
    ],
  });
  await upsertDocument(yasmine, {
    title: 'Concours national MP 2023 : épreuve de physique',
    description: 'Sujet de l\'épreuve de physique du concours national d\'entrée aux cycles de formation d\'ingénieurs, filière MP, session 2023 : mécanique et électromagnétisme.',
    exam: 'concours_ingenieurs', track: 'MP', year: 'Year 2', subject: 'physics', type: 'PAST_PAPER', sessionYear: 2023,
    fileName: 'seed-physique-mp-2023.pdf',
    pages: [
      'Concours national d\'entree aux cycles de formation d\'ingenieurs - Session 2023',
      'Filiere MP - Epreuve de physique - Duree : 4 heures',
      '',
      'Partie A : mecanique. Etude d\'un oscillateur amorti, energie et vitesse du point materiel.',
      'Partie B : electromagnetisme. Champ cree par un circuit, tension et courant induits.',
      '',
      'Les calculatrices sont autorisees.',
    ],
  });
  await upsertDocument(moslem, {
    title: 'TD Informatique : algorithmes de tri et complexité',
    description: 'Série de TD sur le tri par insertion, le tri fusion et le tri rapide en Python, avec calcul de complexité et questions de cours.',
    exam: 'concours_ingenieurs', track: 'MP', year: 'Year 1', subject: 'computer_science', type: 'TD',
    fileName: 'seed-info-td-tris.pdf',
    pages: [
      'Prepa MP - Year 1 - Informatique (Python)',
      '',
      'Exercice 1 : ecrire une fonction tri_insertion(tableau) et donner sa complexite.',
      'Exercice 2 : programme recursif du tri fusion ; justifier la complexite O(n log n).',
      'Exercice 3 : tri rapide, choix du pivot et pire cas.',
      'Exercice 4 : comparer les algorithmes sur une liste deja triee.',
    ],
  });

  console.log(`\nDone. New accounts use the password "${DEFAULT_PASSWORD}":`);
  console.log('  student: moslem.brahem@supcom.tn   owner: ranim.yahyaoui@supcom.ucar.tn');
  console.log('Ranim claims her coworking spaces in the app with "This is my spot".');
}

main()
  .catch((e) => {
    console.error('✘ Seed failed:', e.message);
    process.exitCode = 1;
  })
  .finally(() => mongoose.disconnect());
