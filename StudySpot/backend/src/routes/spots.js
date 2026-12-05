const express = require('express');
const { requireAuth, optionalAuth, requireRole } = require('../middleware/auth');
const spotsController = require('../controllers/spotsController');

const router = express.Router();

router.get('/', optionalAuth, spotsController.listSpots);
router.get('/mine', requireAuth, requireRole('OWNER'), spotsController.listOwnedSpots);
router.get('/:id', optionalAuth, spotsController.getSpot);
router.post('/', requireAuth, requireRole('OWNER'), spotsController.addSpot);
router.patch('/:id', requireAuth, requireRole('OWNER'), spotsController.updateSpot);
router.post('/:id/claim', requireAuth, requireRole('OWNER'), spotsController.requestClaimCode);
router.post(
  '/:id/claim/verify',
  requireAuth,
  requireRole('OWNER'),
  spotsController.verifyClaimCode,
);

module.exports = router;
module.exports.toSpot = spotsController.toSpot;
