
const pool = require('../config/db');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

exports.register = async (req, res) => {
  try {
    const { name, email, password } = req.body;

    if (!name || !email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng nhập đầy đủ name, email, password',
      });
    }

    const [existingUsers] = await pool.execute(
      'SELECT id FROM users WHERE email = ?',
      [email]
    );

    if (existingUsers.length > 0) {
      return res.status(400).json({
        success: false,
        message: 'Email đã tồn tại',
      });
    }

    const hashedPassword = await bcrypt.hash(password, 10);

    const [result] = await pool.execute(
      `
      INSERT INTO users (name, email, password, avatar)
      VALUES (?, ?, ?, ?)
      `,
      [name, email, hashedPassword, null]
    );

    return res.status(201).json({
      success: true,
      message: 'Đăng ký thành công',
      userId: result.insertId,
    });
  } catch (error) {
    console.error('REGISTER ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};

exports.login = async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng nhập email và password',
      });
    }

    const [users] = await pool.execute(
      `
      SELECT id, name, email, password, avatar
      FROM users
      WHERE email = ?
      `,
      [email]
    );

    if (users.length === 0) {
      return res.status(400).json({
        success: false,
        message: 'Email hoặc mật khẩu không đúng',
      });
    }

    const user = users[0];

    const isMatch = await bcrypt.compare(password, user.password);

    if (!isMatch) {
      return res.status(400).json({
        success: false,
        message: 'Email hoặc mật khẩu không đúng',
      });
    }

    const token = jwt.sign(
      {
        id: user.id,
        email: user.email,
      },
      process.env.JWT_SECRET || 'secret_key',
      {
        expiresIn: '7d',
      }
    );

    return res.json({
      success: true,
      message: 'Đăng nhập thành công',
      token,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        avatar: user.avatar,
      },
    });
  } catch (error) {
    console.error('LOGIN ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};

exports.getMe = async (req, res) => {
  try {
    const userId = req.user.id;

    const [rows] = await pool.execute(
      `
      SELECT id, name, email, avatar
      FROM users
      WHERE id = ?
      `,
      [userId]
    );

    if (rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy người dùng',
      });
    }

    return res.json({
      success: true,
      user: rows[0],
    });
  } catch (error) {
    console.error('GET ME ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};

exports.updateProfile = async (req, res) => {
  try {
    const userId = req.user.id;
    const { name, avatar } = req.body;

    const [oldUsers] = await pool.execute(
      `
      SELECT id, name, email, avatar
      FROM users
      WHERE id = ?
      `,
      [userId]
    );

    if (oldUsers.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy người dùng',
      });
    }

    const oldUser = oldUsers[0];
    const newName = (name ?? oldUser.name ?? '').trim();
    const newAvatar =
      avatar === undefined ? oldUser.avatar : (avatar || null);

    if (!newName) {
      return res.status(400).json({
        success: false,
        message: 'Tên không được để trống',
      });
    }

    await pool.execute(
      `
      UPDATE users
      SET name = ?, avatar = ?
      WHERE id = ?
      `,
      [newName, newAvatar, userId]
    );

    const [rows] = await pool.execute(
      `
      SELECT id, name, email, avatar
      FROM users
      WHERE id = ?
      `,
      [userId]
    );

    return res.json({
      success: true,
      message: 'Cập nhật profile thành công',
      user: rows[0],
    });
  } catch (error) {
    console.error('UPDATE PROFILE ERROR:', error);
    return res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message,
    });
  }
};