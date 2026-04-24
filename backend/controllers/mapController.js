
const pool = require('../config/db');

exports.updateLocation = async (req, res) => {
  try {
    const io = req.app.get('io');
    const userId = req.user.id;
    const { latitude, longitude } = req.body;

    if (latitude == null || longitude == null) {
      return res.status(400).json({
        success: false,
        message: 'Thiếu latitude hoặc longitude',
      });
    }

    const [rows] = await pool.execute(
      'SELECT id FROM user_locations WHERE user_id = ?',
      [userId]
    );

    if (rows.length > 0) {
      await pool.execute(
        `
        UPDATE user_locations
        SET latitude = ?, longitude = ?, is_online = 1, last_seen = NOW()
        WHERE user_id = ?
        `,
        [latitude, longitude, userId]
      );
    } else {
      await pool.execute(
        `
        INSERT INTO user_locations (
          user_id,
          latitude,
          longitude,
          is_online,
          last_seen
        )
        VALUES (?, ?, ?, 1, NOW())
        `,
        [userId, latitude, longitude]
      );
    }

    const [friends] = await pool.execute(
      `
      SELECT friend_id
      FROM friends
      WHERE user_id = ?
      `,
      [userId]
    );

    const payload = {
      userId,
      latitude,
      longitude,
      is_online: 1,
      updated_at: new Date().toISOString(),
      last_seen: new Date().toISOString(),
    };

    if (io) {
      for (const friend of friends) {
        io.to(`user_${friend.friend_id}`).emit('friend_location_updated', payload);
      }
    }

    return res.json({
      success: true,
      message: 'Cập nhật vị trí thành công',
    });
  } catch (error) {
    console.error('UPDATE LOCATION ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};

exports.setOffline = async (req, res) => {
  try {
    const io = req.app.get('io');
    const userId = req.user.id;

    await pool.execute(
      `
      UPDATE user_locations
      SET is_online = 0, last_seen = NOW()
      WHERE user_id = ?
      `,
      [userId]
    );

    const [friends] = await pool.execute(
      `
      SELECT friend_id
      FROM friends
      WHERE user_id = ?
      `,
      [userId]
    );

    const payload = {
      userId,
      is_online: 0,
      last_seen: new Date().toISOString(),
    };

    if (io) {
      for (const friend of friends) {
        io.to(`user_${friend.friend_id}`).emit('friend_offline', payload);
      }
    }

    return res.json({
      success: true,
      message: 'Đã chuyển sang offline',
    });
  } catch (error) {
    console.error('SET OFFLINE ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};

exports.getFriendsMap = async (req, res) => {
  try {
    const userId = req.user.id;

    const [friends] = await pool.execute(
      `
      SELECT 
        u.id,
        u.name,
        u.email,
        u.avatar,
        ul.latitude,
        ul.longitude,
        ul.updated_at,
        COALESCE(ul.is_online, 0) AS is_online,
        ul.last_seen
      FROM friends f
      JOIN users u ON u.id = f.friend_id
      LEFT JOIN user_locations ul ON ul.user_id = u.id
      WHERE f.user_id = ?
      ORDER BY u.name ASC
      `,
      [userId]
    );

    return res.json({
      success: true,
      friends,
    });
  } catch (error) {
    console.error('GET FRIENDS MAP ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};

exports.searchFriends = async (req, res) => {
  try {
    const userId = req.user.id;
    const keyword = (req.query.keyword || '').trim();

    const [friends] = await pool.execute(
      `
      SELECT 
        u.id,
        u.name,
        u.email,
        u.avatar,
        ul.latitude,
        ul.longitude,
        ul.updated_at,
        COALESCE(ul.is_online, 0) AS is_online,
        ul.last_seen
      FROM friends f
      JOIN users u ON u.id = f.friend_id
      LEFT JOIN user_locations ul ON ul.user_id = u.id
      WHERE f.user_id = ?
        AND (u.name LIKE ? OR u.email LIKE ?)
      ORDER BY u.name ASC
      `,
      [userId, `%${keyword}%`, `%${keyword}%`]
    );

    return res.json({
      success: true,
      friends,
    });
  } catch (error) {
    console.error('SEARCH FRIENDS ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};