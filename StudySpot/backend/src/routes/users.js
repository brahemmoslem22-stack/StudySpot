const express = require('express');
const { requireAuth } = require('../middleware/auth');
const usersController = require('../controllers/usersController');

const router = express.Router();
router.use(requireAuth);

router.patch('/me', usersController.updateProfile);
router.post('/me/delete', usersController.deleteCurrentUser);
router.get('/search', usersController.searchUsers);
router.get('/:id', usersController.getUserProfile);

module.exports = router;
