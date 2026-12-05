// API tests against a real MongoDB.  They use MONGODB_TEST_URI or a local MongoDB
// (mongodb://127.0.0.1:27017/studyspot_test). If MongoDB isn't running, they are skipped.
process.env.UPLOAD_DIR = require('path').join(require('os').tmpdir(), 'studyspot-test-uploads');
process.env.ANTHROPIC_API_KEY = ''; // use the free checker in tests
process.env.SMTP_HOST = '';

const test = require('node:test');
const assert = require('node:assert');
const fs = require('fs');
const path = require('path');
const mongoose = require('mongoose');
const request = require('supertest');

const app = require('../src/app');
const Spot = require('../src/models/Spot');
const Document = require('../src/models/Document');
const { saveScrapedSpot } = require('../src/services/scraper');

const uri = process.env.MONGODB_TEST_URI || 'mongodb://127.0.0.1:27017/studyspot_test';
let connected = false;

test.before(async () => {
  try {
    await mongoose.connect(uri, { serverSelectionTimeoutMS: 2000 });
    await mongoose.connection.dropDatabase();
    await Promise.all(Object.values(mongoose.models).map((m) => m.syncIndexes()));
    connected = true;
  } catch {
    console.log('MongoDB is not running: API tests skipped');
  }
});
test.after(async () => {
  if (connected) {
    await mongoose.connection.dropDatabase();
    await mongoose.disconnect();
  }
});

const api = () => request(app);
async function register(name, role = 'STUDENT', extra = {}) {
  const email = `${name.toLowerCase().replace(/\s/g, '')}@test.tn`;
  const res = await api().post('/api/auth/register').send({ fullName: name, email, password: 'password123', role, birthDate: '2000-01-01', ...extra });
  assert.strictEqual(res.status, 201, JSON.stringify(res.body));
  return { token: res.body.token, user: res.body.user, auth: { Authorization: `Bearer ${res.body.token}` } };
}

// Captures the claim code printed in dev mode
async function captureConsole(fn) {
  const lines = [];
  const orig = console.log;
  console.log = (...args) => lines.push(args.join(' '));
  try {
    await fn();
  } finally {
    console.log = orig;
  }
  return lines.join('\n');
}

test('auth: register, login, me, wrong password', async (t) => {
  if (!connected) return t.skip();
  const a = await register('Amina Test', 'STUDENT', { specialty: 'Prépa MP', level: 'Year 2', birthDate: '2005-03-01' });
  assert.strictEqual(a.user.role, 'STUDENT');
  assert.strictEqual(a.user.passwordHash, undefined);
  const login = await api().post('/api/auth/login').send({ email: 'aminatest@test.tn', password: 'password123' });
  assert.strictEqual(login.status, 200);
  const bad = await api().post('/api/auth/login').send({ email: 'aminatest@test.tn', password: 'nope' });
  assert.strictEqual(bad.status, 401);
  const me = await api().get('/api/auth/me').set(a.auth);
  assert.strictEqual(me.body.user.email, 'aminatest@test.tn');
  const dup = await api().post('/api/auth/register').send({ fullName: 'X Y', email: 'aminatest@test.tn', password: 'password123', role: 'STUDENT', birthDate: '2000-01-01' });
  assert.strictEqual(dup.status, 409);
});

test('spots: scraped spots without contact are hidden; owner claims with the emailed code; re-scrape keeps owner edits', async (t) => {
  if (!connected) return t.skip();
  await saveScrapedSpot({ source: 'OSM', sourceId: 'node/1', name: 'Hidden Café', type: 'CAFE', city: 'Tunis', location: { type: 'Point', coordinates: [10.18, 36.8] } });
  await saveScrapedSpot({ source: 'WORKIN', sourceId: 'tunis/hub', name: 'The Hub', type: 'COWORKING', city: 'Tunis', email: 'boss@hub.tn', openingHours: 'Mo-Fr 09:00-18:00', location: { type: 'Point', coordinates: [10.2, 36.82] } });

  const list = await api().get('/api/spots'); // guests can browse
  assert.deepStrictEqual(list.body.spots.map((s) => s.name), ['The Hub']);
  const near = await api().get('/api/spots?lat=36.82&lng=10.2&radiusKm=5');
  assert.strictEqual(near.body.spots[0].distanceKm, 0);
  const hub = list.body.spots[0];

  const owner = await register('Olfa Owner', 'OWNER');
  const detail = await api().get(`/api/spots/${hub.id}`).set(owner.auth);
  assert.deepStrictEqual(detail.body.spot.claimChannels.map((c) => c.channel), ['EMAIL']);
  assert.strictEqual(detail.body.spot.claimChannels[0].destination, 'bo**@hub.tn');

  const student = await register('Sami Student');
  assert.strictEqual((await api().post(`/api/spots/${hub.id}/claim`).set(student.auth).send({ channel: 'EMAIL' })).status, 403);

  let sent;
  const printed = await captureConsole(async () => {
    sent = await api().post(`/api/spots/${hub.id}/claim`).set(owner.auth).send({ channel: 'EMAIL' });
  });
  assert.strictEqual(sent.status, 200);
  const code = printed.match(/code to manage "The Hub" is (\d{6})/)[1];
  assert.strictEqual((await api().post(`/api/spots/${hub.id}/claim/verify`).set(owner.auth).send({ code: '000000' })).status, 400);
  const ok = await api().post(`/api/spots/${hub.id}/claim/verify`).set(owner.auth).send({ code });
  assert.strictEqual(ok.status, 200);
  assert.strictEqual(ok.body.spot.isMine, true);

  // Another owner can't claim it now
  const other = await register('Other Owner', 'OWNER');
  assert.strictEqual((await api().post(`/api/spots/${hub.id}/claim`).set(other.auth).send({ channel: 'EMAIL' })).status, 409);

  // Owner updates availability and hours
  const upd = await api().patch(`/api/spots/${hub.id}`).set(owner.auth).send({ status: 'CLOSED', seatsTotal: 30, seatsAvailable: 4, openingHours: 'Mo-Sa 08:00-20:00' });
  assert.strictEqual(upd.status, 200);
  assert.strictEqual(upd.body.spot.openNow, false);
  assert.strictEqual((await api().patch(`/api/spots/${hub.id}`).set(other.auth).send({ name: 'Mine' })).status, 403);
  assert.strictEqual((await api().patch(`/api/spots/${hub.id}`).set(owner.auth).send({ seatsAvailable: 99 })).status, 400);

  // Re-scrape: the owner's hours stay, new scraped info fills the gaps
  await saveScrapedSpot({ source: 'WORKIN', sourceId: 'tunis/hub', name: 'The Hub', city: 'Tunis', openingHours: 'Mo-Fr 10:00-12:00', website: 'https://hub.tn' });
  const after = await Spot.findById(hub.id);
  assert.strictEqual(after.openingHours, 'Mo-Sa 08:00-20:00');
  assert.strictEqual(after.website, 'https://hub.tn');
  assert.strictEqual(String(after.ownerId), owner.user.id);

  // Owners can add a spot that scraping missed
  const added = await api().post('/api/spots').set(owner.auth).send({ name: 'New Space', city: 'Sfax', lat: 34.74, lng: 10.76 });
  assert.strictEqual(added.status, 201);
  const mine = await api().get('/api/spots/mine').set(owner.auth);
  assert.strictEqual(mine.body.spots.length, 2);
});

test('groups: create errors, join request, accept, capacity, my groups, chat with files, friends', async (t) => {
  if (!connected) return t.skip();
  const admin = await register('Yasmine Admin', 'STUDENT', { specialty: 'Engineering', level: 'Year 2', birthDate: '2005-01-01', city: 'Tunis' });
  const lina = await register('Lina Join', 'STUDENT', { specialty: 'Engineering', level: 'Year 2', birthDate: '2005-06-01', city: 'Tunis' });
  const karim = await register('Karim Late', 'STUDENT', { specialty: 'Business', level: 'Year 1' });
  const owner = await register('Owner Groups', 'OWNER');

  const bad = await api().post('/api/groups').set(admin.auth).send({ name: '', specialty: 'Engineering', level: 'Year 2', meetingPlace: 'Lac 2', days: [3], startTime: '10:00', endTime: '12:00', maxMembers: 2 });
  assert.strictEqual(bad.status, 400);
  assert.strictEqual(bad.body.fields.name, 'Add a group name so others can find it.');
  assert.strictEqual((await api().post('/api/groups').set(owner.auth).send({})).status, 403);

  const created = await api().post('/api/groups').set(admin.auth).send({ name: 'Software Engineering Sprint', specialty: 'Engineering', level: 'Year 2', meetingPlace: 'Lac 2, Tunis', days: [3, 6], startTime: '10:00', endTime: '12:00', maxMembers: 2, whatsappLink: 'https://chat.whatsapp.com/abc' });
  assert.strictEqual(created.status, 201);
  const g = created.body.group;
  assert.strictEqual(g.isAdmin, true);

  // Lina sees it with a high match, without the WhatsApp link
  const list = await api().get('/api/groups').set(lina.auth);
  assert.strictEqual(list.body.groups[0].id, g.id);
  assert.ok(list.body.groups[0].match >= 90);
  assert.strictEqual(list.body.groups[0].whatsappLink, '');

  const r1 = await api().post(`/api/groups/${g.id}/requests`).set(lina.auth);
  assert.strictEqual(r1.status, 201);
  assert.strictEqual((await api().post(`/api/groups/${g.id}/requests`).set(lina.auth)).status, 409);
  const r2 = await api().post(`/api/groups/${g.id}/requests`).set(karim.auth);
  assert.strictEqual(r2.status, 201);

  const pending = await api().get(`/api/groups/${g.id}/requests`).set(admin.auth);
  assert.strictEqual(pending.body.requests.length, 2);
  assert.strictEqual((await api().get(`/api/groups/${g.id}/requests`).set(lina.auth)).status, 403);

  const mineBefore = await api().get('/api/groups/mine').set(admin.auth);
  assert.strictEqual(mineBefore.body.managed[0].pendingRequests, 2);

  const linaReq = pending.body.requests.find((r) => r.student.fullName === 'Lina Join');
  const karimReq = pending.body.requests.find((r) => r.student.fullName === 'Karim Late');
  assert.strictEqual((await api().post(`/api/groups/${g.id}/requests/${linaReq.id}/accept`).set(admin.auth)).body.status, 'ACCEPTED');
  // Group of 2 is now full → Karim is declined automatically with a reason
  assert.strictEqual((await api().post(`/api/groups/${g.id}/requests/${karimReq.id}/accept`).set(admin.auth)).status, 409);
  const karimMine = await api().get('/api/groups/mine').set(karim.auth);
  assert.strictEqual(karimMine.body.requests[0].status, 'DECLINED');
  assert.match(karimMine.body.requests[0].reason, /full/);

  // Lina is a member: she gets the chat and the WhatsApp link
  const detail = await api().get(`/api/groups/${g.id}`).set(lina.auth);
  assert.strictEqual(detail.body.group.isMember, true);
  assert.strictEqual(detail.body.group.whatsappLink, 'https://chat.whatsapp.com/abc');
  const convId = detail.body.group.conversationId;
  assert.ok(convId);

  // Group chat: text, then a photo; polling with ?after
  const m1 = await api().post(`/api/chat/${convId}/messages`).set(admin.auth).field('text', 'Hello team');
  assert.strictEqual(m1.status, 201);
  const png = Buffer.from('89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000d4944415478da63f8ffff3f0005fe02fea7d6a4b00000000049454e44ae426082', 'hex');
  const m2 = await api().post(`/api/chat/${convId}/messages`).set(lina.auth).attach('file', png, 'board.png');
  assert.strictEqual(m2.body.message.attachment.kind, 'IMAGE');
  const poll = await api().get(`/api/chat/${convId}/messages?after=${encodeURIComponent(m1.body.message.createdAt)}`).set(admin.auth);
  assert.deepStrictEqual(poll.body.messages.map((m) => m.id), [m2.body.message.id]);
  const img = await api().get(`/api/chat/messages/${m2.body.message.id}/attachment`).set(admin.auth);
  assert.strictEqual(img.status, 200);
  assert.strictEqual(img.headers['content-type'], 'image/png');
  assert.strictEqual((await api().get(`/api/chat/${convId}/messages`).set(karim.auth)).status, 404);

  // Friends and private chat
  assert.strictEqual((await api().post('/api/chat/direct/' + karim.user.id).set(lina.auth)).status, 403);
  const fr = await api().post('/api/friends/requests').set(lina.auth).send({ userId: karim.user.id });
  assert.strictEqual(fr.status, 201);
  assert.strictEqual((await api().post('/api/friends/requests').set(karim.auth).send({ userId: lina.user.id })).status, 409);
  assert.strictEqual((await api().post(`/api/friends/requests/${fr.body.request.id}/accept`).set(lina.auth)).status, 404); // only the receiver
  assert.strictEqual((await api().post(`/api/friends/requests/${fr.body.request.id}/accept`).set(karim.auth)).body.status, 'ACCEPTED');
  const direct = await api().post('/api/chat/direct/' + karim.user.id).set(lina.auth);
  assert.strictEqual(direct.status, 200);
  await api().post(`/api/chat/${direct.body.conversationId}/messages`).set(karim.auth).field('text', 'Salut !');
  const convs = await api().get('/api/chat/conversations').set(lina.auth);
  assert.strictEqual(convs.body.conversations[0].title, 'Karim Late');
  assert.strictEqual(convs.body.conversations[0].lastMessagePreview, 'Salut !');
});

async function waitForCheck(auth, id) {
  for (let i = 0; i < 50; i += 1) {
    const res = await api().get(`/api/documents/${id}`).set(auth);
    if (res.body.document.status !== 'CHECKING') return res.body.document;
    await new Promise((r) => setTimeout(r, 200));
  }
  throw new Error('check did not finish');
}

test('documents: upload is checked, approved docs are public, wrong subject and duplicates are rejected', async (t) => {
  if (!connected) return t.skip();
  const s = await register('Doc Student');
  const other = await register('Other Reader');
  const maths = fs.readFileSync(path.join(__dirname, 'fixtures', 'maths_mp_2023.pdf'));
  const chem = fs.readFileSync(path.join(__dirname, 'fixtures', 'chemistry_notes.pdf'));
  const base = { title: 'Maths MP 2023', exam: 'concours_ingenieurs', track: 'MP', year: 'Year 2', subject: 'maths', type: 'PAST_PAPER', sessionYear: '2023' };

  const catalog = await api().get('/api/catalog');
  assert.ok(catalog.body.exams.find((e) => e.id === 'concours_ingenieurs'));

  const noYear = await api().post('/api/documents').set(s.auth).field({ ...base, sessionYear: '' }).attach('file', maths, 'm.pdf');
  assert.strictEqual(noYear.status, 400);
  const notExam = await api().post('/api/documents').set(s.auth).field({ ...base, exam: 'telecom' }).attach('file', maths, 'm.pdf');
  assert.strictEqual(notExam.status, 400);
  const exe = await api().post('/api/documents').set(s.auth).field(base).attach('file', Buffer.from('MZ fake exe'), 'virus.pdf');
  assert.strictEqual(exe.status, 415);

  const up = await api().post('/api/documents').set(s.auth).field(base).attach('file', maths, 'maths.pdf');
  assert.strictEqual(up.status, 201);
  assert.strictEqual(up.body.document.status, 'CHECKING');
  const checked = await waitForCheck(s.auth, up.body.document.id);
  assert.strictEqual(checked.status, 'APPROVED', JSON.stringify(checked.check));
  assert.strictEqual(checked.check.method, 'REFERENCE');

  const pub = await api().get('/api/documents?exam=concours_ingenieurs&track=MP&subject=maths');
  assert.strictEqual(pub.body.documents.length, 1);
  assert.strictEqual(pub.body.documents[0].check, undefined); // reasons are private
  const dl = await api().get(`/api/documents/${up.body.document.id}/download`).set(other.auth);
  assert.strictEqual(dl.status, 200);
  assert.strictEqual(dl.headers['content-type'], 'application/pdf');

  const dup = await api().post('/api/documents').set(other.auth).field(base).attach('file', maths, 'copy.pdf');
  const dupChecked = await waitForCheck(other.auth, dup.body.document.id);
  assert.strictEqual(dupChecked.status, 'REJECTED');
  assert.match(dupChecked.check.reasons.join(' '), /already in Study Spot/);

  const wrong = await api().post('/api/documents').set(s.auth).field({ ...base, title: 'Chem as maths', type: 'COURSE', sessionYear: '' }).attach('file', chem, 'chem.pdf');
  const wrongChecked = await waitForCheck(s.auth, wrong.body.document.id);
  assert.strictEqual(wrongChecked.status, 'REJECTED');
  // Rejected documents are not public and their file is deleted
  assert.strictEqual((await api().get(`/api/documents/${wrong.body.document.id}`).set(other.auth)).status, 404);
  const stored = await Document.findById(wrong.body.document.id).select('+fileName');
  assert.strictEqual(stored.fileName, undefined);

  const mine = await api().get('/api/documents/mine').set(s.auth);
  assert.strictEqual(mine.body.documents.length, 2);
});

test('auth: you must be 18 or older to sign up or to set your birth date', async (t) => {
  if (!connected) return t.skip();
  const now = new Date();
  const iso = (years, days = 0) => new Date(Date.UTC(now.getUTCFullYear() - years, now.getUTCMonth(), now.getUTCDate() + days)).toISOString();
  const send = (email, role, birthDate) => api().post('/api/auth/register').send({ fullName: 'Young Person', email, password: 'password123', role, birthDate });

  const young = await send('young@test.tn', 'STUDENT', iso(18, 1)); // turns 18 tomorrow
  assert.strictEqual(young.status, 400);
  assert.strictEqual(young.body.error || young.body.message, 'You must be 18 or older');
  assert.strictEqual((await send('youngowner@test.tn', 'OWNER', iso(17))).status, 400);
  assert.strictEqual((await send('nobirth@test.tn', 'STUDENT', undefined)).status, 400);
  assert.strictEqual((await send('today18@test.tn', 'STUDENT', iso(18))).status, 201); // 18 today
  const owner = await send('adultowner@test.tn', 'OWNER', iso(30));
  assert.strictEqual(owner.status, 201);

  const edit = await api().patch('/api/users/me').set({ Authorization: `Bearer ${owner.body.token}` }).send({ birthDate: iso(16) });
  assert.strictEqual(edit.status, 400);
});

test('delete account: student data is cleaned up, owner spots are released', async (t) => {
  if (!connected) return t.skip();
  const Group = require('../src/models/Group');
  const Conversation = require('../src/models/Conversation');
  const FriendRequest = require('../src/models/FriendRequest');
  const leaver = await register('Leaving Student', 'STUDENT', { specialty: 'Engineering', level: 'Year 2', city: 'Tunis' });
  const friend = await register('Staying Friend', 'STUDENT', { specialty: 'Engineering', level: 'Year 2', city: 'Tunis' });
  const form = { name: 'Leaver group', specialty: 'Engineering', level: 'Year 2', meetingPlace: 'Lac 2, Tunis', days: [1], startTime: '10:00', endTime: '12:00', maxMembers: 4 };

  // The leaver creates a group, and is a member of the friend's group
  const own = await api().post('/api/groups').set(leaver.auth).send(form);
  assert.strictEqual(own.status, 201, JSON.stringify(own.body));
  const other = await api().post('/api/groups').set(friend.auth).send({ ...form, name: 'Friend group' });
  const req = await api().post(`/api/groups/${other.body.group.id}/requests`).set(leaver.auth);
  await api().post(`/api/groups/${other.body.group.id}/requests/${req.body.request.id}/accept`).set(friend.auth);
  const otherConv = await Conversation.findOne({ type: 'GROUP', groupId: other.body.group.id });
  await api().post(`/api/chat/${otherConv._id}/messages`).set(leaver.auth).field('text', 'Bye all');

  // Friends with a private chat
  const fr = await api().post('/api/friends/requests').set(leaver.auth).send({ userId: friend.user.id });
  await api().post(`/api/friends/requests/${fr.body.request.id}/accept`).set(friend.auth);
  await api().post('/api/chat/direct/' + friend.user.id).set(leaver.auth);

  // Wrong password: nothing happens (and no 401, so the app does not log out)
  assert.strictEqual((await api().post('/api/users/me/delete').set(leaver.auth).send({ password: 'nope' })).status, 400);
  assert.strictEqual((await api().post('/api/users/me/delete').set(leaver.auth).send({ password: 'password123' })).status, 200);

  assert.strictEqual((await api().get('/api/auth/me').set(leaver.auth)).status, 401);
  assert.strictEqual(await Group.exists({ _id: own.body.group.id }), null);
  assert.strictEqual(await Conversation.exists({ type: 'GROUP', groupId: own.body.group.id }), null);
  const stayed = await Group.findById(other.body.group.id);
  assert.deepStrictEqual(stayed.memberIds.map(String), [friend.user.id]);
  assert.strictEqual(await FriendRequest.exists({ $or: [{ senderId: leaver.user.id }, { receiverId: leaver.user.id }] }), null);
  const convs = await api().get('/api/chat/conversations').set(friend.auth);
  assert.ok(!convs.body.conversations.some((c) => c.type === 'DIRECT'));
  const msgs = await api().get(`/api/chat/${otherConv._id}/messages`).set(friend.auth);
  assert.strictEqual(msgs.body.messages[0].senderName, 'Deleted user');

  // Owner: the spot stays, without an owner
  const owner = await register('Leaving Owner', 'OWNER');
  const spot = new Spot({ source: 'OWNER', ownerId: owner.user.id, name: 'Owner Café', type: 'CAFE', city: 'Tunis', phone: '+216 11 111 111', location: { type: 'Point', coordinates: [10.1, 36.8] } });
  await spot.save({ validateBeforeSave: false });
  assert.strictEqual((await api().post('/api/users/me/delete').set(owner.auth).send({ password: 'password123' })).status, 200);
  const after = await Spot.findById(spot._id);
  assert.strictEqual(after.ownerId, null);
});
