// const express = require('express');
// const router = express.Router();
// const { verifyToken } = require('../middleware/authMiddleware');
// const friendController = require('../controllers/friendController');

// router.get('/search-users', verifyToken, friendController.searchUsers);
// router.post('/send-request', verifyToken, friendController.sendFriendRequest);
// router.get('/requests', verifyToken, friendController.getFriendRequests);
// router.post('/accept-request', verifyToken, friendController.acceptFriendRequest);
// router.get('/my-friends', verifyToken, friendController.getMyFriends);

// module.exports = router;




// const express = require('express');

// const router = express.Router();
// const { verifyToken } = require('../middleware/authMiddleware');
// const friendController = require('../controllers/friendController');

// router.get('/search-users', verifyToken, friendController.searchUsers);
// router.post('/send-request', verifyToken, friendController.sendFriendRequest);
// router.get('/requests', verifyToken, friendController.getFriendRequests);
// router.post('/accept-request', verifyToken, friendController.acceptFriendRequest);
// router.get('/my-friends', verifyToken, friendController.getMyFriends);

// module.exports = router;


const express = require('express');
const router = express.Router();
const { verifyToken } = require('../middleware/authMiddleware');
const friendController = require('../controllers/friendController');

router.get('/search-users', verifyToken, friendController.searchUsers);
router.post('/send-request', verifyToken, friendController.sendFriendRequest);
router.get('/requests', verifyToken, friendController.getFriendRequests);
router.post('/accept-request', verifyToken, friendController.acceptFriendRequest);
router.get('/my-friends', verifyToken, friendController.getMyFriends);

module.exports = router;