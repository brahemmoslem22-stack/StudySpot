const express = require('express');
const { requireAuth, requireRole } = require('../middleware/auth');
const groupsController = require('../controllers/groupsController');

const router = express.Router();
router.use(requireAuth, requireRole('STUDENT'));

router.get('/', groupsController.listGroups);
router.get('/mine', groupsController.listMyGroups);
router.get('/:id', groupsController.getGroup);
router.post('/', groupsController.createGroup);
router.patch('/:id', groupsController.updateGroup);
router.delete('/:id', groupsController.deleteStudyGroup);
router.post('/:id/leave', groupsController.leaveGroup);
router.post('/:id/requests', groupsController.createJoinRequest);
router.get('/:id/requests', groupsController.listJoinRequests);
router.post(
  '/:id/requests/:requestId/:action',
  groupsController.respondToJoinRequest,
);

module.exports = router;
