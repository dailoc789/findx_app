// const express = require('express');
// const router = express.Router();
// const mapController = require('../controllers/mapController');
// const { verifyToken } = require('../middleware/authMiddleware');

// router.post('/update-location', verifyToken, mapController.updateLocation);
// router.get('/friends-map', verifyToken, mapController.getFriendsMap);
// router.get('/search-friends', verifyToken, mapController.searchFriends);

// module.exports = router;




// const express = require('express');
// const router = express.Router();
// const mapController = require('../controllers/mapController');
// const { verifyToken } = require('../middleware/authMiddleware');

// router.post('/update-location', verifyToken, mapController.updateLocation);
// router.post('/set-offline', verifyToken, mapController.setOffline);
// router.get('/friends-map', verifyToken, mapController.getFriendsMap);
// router.get('/search-friends', verifyToken, mapController.searchFriends);

// module.exports = router;




const express = require('express');
const router = express.Router();
const mapController = require('../controllers/mapController');
const { verifyToken } = require('../middleware/authMiddleware');

router.post('/update-location', verifyToken, mapController.updateLocation);
router.post('/set-offline', verifyToken, mapController.setOffline);
router.get('/friends-map', verifyToken, mapController.getFriendsMap);
router.get('/search-friends', verifyToken, mapController.searchFriends);

module.exports = router;