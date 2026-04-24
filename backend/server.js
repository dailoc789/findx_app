// const express = require('express');
// const cors = require('cors');
// require('dotenv').config();

// const authRoutes = require('./routes/authRoutes');
// const mapRoutes = require('./routes/mapRoutes');
// const friendRoutes = require('./routes/friendRoutes');

// const app = express();

// app.use(cors());
// app.use(express.json());

// app.get('/', (req, res) => {
//   res.send('API chạy OK');
// });

// app.use('/api/auth', authRoutes);
// app.use('/api/map', mapRoutes);
// app.use('/api/friends', friendRoutes);

// const PORT = process.env.PORT || 3000;


// // máy ảo dùng này

// // app.listen(PORT, () => {
// //   console.log(`Server chạy tại http://localhost:${PORT}`);
// //   console.log('DB_NAME =', process.env.DB_NAME);
// // });

// // máy thật
// app.listen(PORT, '0.0.0.0', () => {
//   console.log(`Server chạy tại: http://192.168.2.10:${PORT}`);
//   console.log('DB_NAME =', process.env.DB_NAME);
// });






// const express = require('express');
// const cors = require('cors');
// const http = require('http');
// const { Server } = require('socket.io');
// require('dotenv').config();

// const authRoutes = require('./routes/authRoutes');
// const mapRoutes = require('./routes/mapRoutes');
// const friendRoutes = require('./routes/friendRoutes');

// const app = express();
// const server = http.createServer(app); // 🔥 quan trọng

// // 🔥 socket realtime
// const io = new Server(server, {
//   cors: {
//     origin: '*',
//     methods: ['GET', 'POST'],
//   },
// });

// // cho controller dùng io
// app.set('io', io);

// // middleware
// app.use(cors());
// app.use(express.json());

// // test API
// app.get('/', (req, res) => {
//   res.send('API chạy OK');
// });

// // routes
// app.use('/api/auth', authRoutes);
// app.use('/api/map', mapRoutes);
// app.use('/api/friends', friendRoutes);

// // 🔥 SOCKET LOGIC
// io.on('connection', (socket) => {
//   console.log('🔌 User connected:', socket.id);

//   // user join room riêng
//   socket.on('join_user_room', (userId) => {
//     socket.join(`user_${userId}`);
//     console.log(`👤 User ${userId} joined room`);
//   });

//   socket.on('disconnect', () => {
//     console.log('❌ User disconnected:', socket.id);
//   });
// });

// const PORT = process.env.PORT || 3000;

// // ⚠️ PHẢI DÙNG server.listen (KHÔNG dùng app.listen nữa)
// server.listen(PORT, '0.0.0.0', () => {
//   console.log(`🚀 Server chạy tại: http://192.168.2.10:${PORT}`);
//   console.log('DB_NAME =', process.env.DB_NAME);
// });




const express = require('express');
const cors = require('cors');
const http = require('http');
const { Server } = require('socket.io');
require('dotenv').config();

const authRoutes = require('./routes/authRoutes');
const mapRoutes = require('./routes/mapRoutes');
const friendRoutes = require('./routes/friendRoutes');

const app = express();
const server = http.createServer(app);

const io = new Server(server, {
  cors: {
    origin: '*',
  },
});

app.set('io', io);

app.use(cors());
app.use(express.json());

app.get('/', (req, res) => {
  res.send('API chạy OK');
});

app.use('/api/auth', authRoutes);
app.use('/api/map', mapRoutes);
app.use('/api/friends', friendRoutes);

io.on('connection', (socket) => {
  console.log('SOCKET CONNECTED:', socket.id);

  socket.on('join_user_room', (userId) => {
    socket.join(`user_${userId}`);
    console.log(`USER ${userId} JOINED ROOM user_${userId}`);
  });

  socket.on('disconnect', () => {
    console.log('SOCKET DISCONNECTED:', socket.id);
  });
});

const PORT = process.env.PORT || 3000;

server.listen(PORT, '0.0.0.0', () => {
  console.log(`Server chạy tại: http://192.168.2.10:${PORT}`);
  console.log('DB_NAME =', process.env.DB_NAME);
});