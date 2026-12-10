// Shows what is in the database: accounts, friends, owners and their spots, groups, documents.
//   npm run demo
// Read only: it never changes anything.
const mongoose = require('mongoose');
const config = require('../src/config');
const User = require('../src/models/User');
const Spot = require('../src/models/Spot');
const Group = require('../src/models/Group');
const Document = require('../src/models/Document');
const FriendRequest = require('../src/models/FriendRequest');

const title = (text) => console.log(`\n=== ${text} ===`);

async function main() {
  await mongoose.connect(config.mongoUri);
  console.log(`Database: ${mongoose.connection.name}`);

  const users = await User.find().sort({ role: -1, email: 1 });
  const nameOf = new Map(users.map((u) => [String(u._id), u.fullName]));
  title(`Accounts (${users.length}). Demo password: password123`);
  for (const u of users) {
    const details = u.role === 'OWNER' ? u.phone || '' : [u.specialty, u.level].filter(Boolean).join(', ');
    console.log(`  ${u.role.padEnd(7)} ${u.email.padEnd(32)} ${u.fullName}${details ? `  (${details})` : ''}`);
  }

  const friendships = await FriendRequest.find({ status: { $in: ['ACCEPTED', 'PENDING'] } });
  title(`Friends (${friendships.length})`);
  for (const f of friendships) {
    const link = f.status === 'ACCEPTED' ? '<->' : ' ->';
    console.log(`  ${nameOf.get(String(f.senderId))} ${link} ${nameOf.get(String(f.receiverId))}${f.status === 'PENDING' ? '  (request waiting)' : ''}`);
  }

  const owned = await Spot.find({ ownerId: { $ne: null } }).sort({ name: 1 });
  title(`Spots with an owner (${owned.length})`);
  for (const s of owned) {
    console.log(`  ${s.name} [${s.type}], ${s.city}. Owner: ${nameOf.get(String(s.ownerId))}. Contact: ${s.email || '-'} / ${s.phone || '-'}`);
  }
  const byType = await Spot.aggregate([{ $group: { _id: '$type', count: { $sum: 1 } } }]);
  console.log(`  All spots: ${byType.map((t) => `${t.count} ${t._id.toLowerCase()}`).join(', ') || 'none'}`);

  const groups = await Group.find().sort({ name: 1 });
  title(`Study groups (${groups.length})`);
  for (const g of groups) {
    console.log(`  ${g.name}, created by ${nameOf.get(String(g.creatorId))}, ${g.memberIds.length} member(s)${g.isOnline ? ', online' : `, ${g.meetingPlace}`}`);
  }

  const documents = await Document.find().sort({ createdAt: 1 });
  title(`Documents (${documents.length})`);
  for (const d of documents) {
    console.log(`  [${d.status}] ${d.title} (${d.type}, ${d.subject}), by ${nameOf.get(String(d.uploaderId))}`);
  }
  console.log('');
}

main()
  .catch((e) => {
    console.error('Could not read the database:', e.message);
    process.exitCode = 1;
  })
  .finally(() => mongoose.disconnect());
