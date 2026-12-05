const express = require('express');
const { requireAuth, requireRole } = require('../middleware/auth');
const friendsController = require('../controllers/friendsController');

const router = express.Router();
router.use(requireAuth, requireRole('STUDENT'));

router.get('/', friendsController.getFriends);
router.post('/requests', friendsController.sendFriendRequest);
router.post('/requests/:id/:action', friendsController.respondToFriendRequest);
router.delete('/:userId', friendsController.removeFriend);

module.exports = router;
module.exports.friendIdsOf = friendsController.friendIdsOf;
