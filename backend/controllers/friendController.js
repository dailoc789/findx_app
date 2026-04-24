
const pool = require('../config/db');

exports.searchUsers = async (req, res) => {
  try {
    const userId = req.user.id;
    const keyword = (req.query.keyword || '').trim();

    const [users] = await pool.execute(
      `
      SELECT u.id, u.name, u.email, u.avatar
      FROM users u
      WHERE u.id != ?
        AND (u.name LIKE ? OR u.email LIKE ?)
        AND u.id NOT IN (
          SELECT f.friend_id
          FROM friends f
          WHERE f.user_id = ?
        )
        AND u.id NOT IN (
          SELECT fr.receiver_id
          FROM friend_requests fr
          WHERE fr.sender_id = ? AND fr.status = 'pending'
        )
        AND u.id NOT IN (
          SELECT fr.sender_id
          FROM friend_requests fr
          WHERE fr.receiver_id = ? AND fr.status = 'pending'
        )
      ORDER BY u.name ASC
      LIMIT 20
      `,
      [
        userId,
        `%${keyword}%`,
        `%${keyword}%`,
        userId,
        userId,
        userId,
      ]
    );

    return res.json({
      success: true,
      users,
    });
  } catch (error) {
    console.error('SEARCH USERS ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};

exports.sendFriendRequest = async (req, res) => {
  try {
    const io = req.app.get('io');
    const senderId = req.user.id;
    const { receiverId } = req.body;

    if (!receiverId) {
      return res.status(400).json({
        success: false,
        message: 'Thiếu receiverId',
      });
    }

    if (Number(receiverId) === Number(senderId)) {
      return res.status(400).json({
        success: false,
        message: 'Không thể tự kết bạn',
      });
    }

    const [receiverRows] = await pool.execute(
      'SELECT id FROM users WHERE id = ?',
      [receiverId]
    );

    if (receiverRows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy người dùng',
      });
    }

    const [friendRows] = await pool.execute(
      `
      SELECT id
      FROM friends
      WHERE user_id = ? AND friend_id = ?
      `,
      [senderId, receiverId]
    );

    if (friendRows.length > 0) {
      return res.status(400).json({
        success: false,
        message: 'Đã là bạn bè',
      });
    }

    const [pendingRows] = await pool.execute(
      `
      SELECT id
      FROM friend_requests
      WHERE sender_id = ? AND receiver_id = ? AND status = 'pending'
      `,
      [senderId, receiverId]
    );

    if (pendingRows.length > 0) {
      return res.status(400).json({
        success: false,
        message: 'Đã gửi lời mời trước đó',
      });
    }

    const [reversePendingRows] = await pool.execute(
      `
      SELECT id
      FROM friend_requests
      WHERE sender_id = ? AND receiver_id = ? AND status = 'pending'
      `,
      [receiverId, senderId]
    );

    if (reversePendingRows.length > 0) {
      return res.status(400).json({
        success: false,
        message: 'Người này đã gửi lời mời cho bạn, hãy vào mục lời mời để chấp nhận',
      });
    }

    const [result] = await pool.execute(
      `
      INSERT INTO friend_requests (sender_id, receiver_id, status)
      VALUES (?, ?, 'pending')
      `,
      [senderId, receiverId]
    );

    const [senderRows] = await pool.execute(
      `
      SELECT id, name, email, avatar
      FROM users
      WHERE id = ?
      `,
      [senderId]
    );

    if (io) {
      io.to(`user_${receiverId}`).emit('new_friend_request', {
        requestId: result.insertId,
        sender: senderRows[0] || { id: senderId },
      });
    }

    return res.json({
      success: true,
      message: 'Gửi lời mời kết bạn thành công',
    });
  } catch (error) {
    console.error('SEND FRIEND REQUEST ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};

exports.getFriendRequests = async (req, res) => {
  try {
    const userId = req.user.id;

    const [requests] = await pool.execute(
      `
      SELECT 
        fr.id,
        fr.sender_id,
        fr.status,
        fr.created_at,
        u.name,
        u.email,
        u.avatar
      FROM friend_requests fr
      JOIN users u ON u.id = fr.sender_id
      WHERE fr.receiver_id = ? AND fr.status = 'pending'
      ORDER BY fr.created_at DESC
      `,
      [userId]
    );

    return res.json({
      success: true,
      requests,
    });
  } catch (error) {
    console.error('GET FRIEND REQUESTS ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};

exports.acceptFriendRequest = async (req, res) => {
  try {
    const io = req.app.get('io');
    const userId = req.user.id;
    const { requestId } = req.body;

    if (!requestId) {
      return res.status(400).json({
        success: false,
        message: 'Thiếu requestId',
      });
    }

    const [requests] = await pool.execute(
      `
      SELECT *
      FROM friend_requests
      WHERE id = ? AND receiver_id = ? AND status = 'pending'
      `,
      [requestId, userId]
    );

    if (requests.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy lời mời',
      });
    }

    const request = requests[0];
    const senderId = request.sender_id;

    const connection = await pool.getConnection();

    try {
      await connection.beginTransaction();

      await connection.execute(
        `
        UPDATE friend_requests
        SET status = 'accepted'
        WHERE id = ?
        `,
        [requestId]
      );

      const [alreadyFriend1] = await connection.execute(
        `
        SELECT id
        FROM friends
        WHERE user_id = ? AND friend_id = ?
        `,
        [userId, senderId]
      );

      if (alreadyFriend1.length === 0) {
        await connection.execute(
          `
          INSERT INTO friends (user_id, friend_id)
          VALUES (?, ?)
          `,
          [userId, senderId]
        );
      }

      const [alreadyFriend2] = await connection.execute(
        `
        SELECT id
        FROM friends
        WHERE user_id = ? AND friend_id = ?
        `,
        [senderId, userId]
      );

      if (alreadyFriend2.length === 0) {
        await connection.execute(
          `
          INSERT INTO friends (user_id, friend_id)
          VALUES (?, ?)
          `,
          [senderId, userId]
        );
      }

      await connection.commit();
    } catch (txError) {
      await connection.rollback();
      throw txError;
    } finally {
      connection.release();
    }

    const [currentUserRows] = await pool.execute(
      `
      SELECT id, name, email, avatar
      FROM users
      WHERE id = ?
      `,
      [userId]
    );

    const [senderRows] = await pool.execute(
      `
      SELECT id, name, email, avatar
      FROM users
      WHERE id = ?
      `,
      [senderId]
    );

    if (io) {
      io.to(`user_${senderId}`).emit('friend_request_accepted', {
        friend: currentUserRows[0] || { id: userId },
      });

      io.to(`user_${userId}`).emit('friend_request_accepted', {
        friend: senderRows[0] || { id: senderId },
      });

      io.to(`user_${userId}`).emit('friend_list_updated');
      io.to(`user_${senderId}`).emit('friend_list_updated');
    }

    return res.json({
      success: true,
      message: 'Đã chấp nhận kết bạn',
    });
  } catch (error) {
    console.error('ACCEPT FRIEND REQUEST ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};

exports.getMyFriends = async (req, res) => {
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
    console.error('GET MY FRIENDS ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};