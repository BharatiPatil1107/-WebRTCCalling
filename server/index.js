const express = require('express');
const http = require('http');
const { Server } = require('socket.io');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST"]
  }
});

// Map to store userId -> socketId
const users = new Map();

io.on('connection', (socket) => {
  console.log('User connected:', socket.id);

  // When a user logs in, they register their Odoo userId
  socket.on('register', (userId) => {
    users.set(userId, socket.id);
    console.log(`User ${userId} registered with socket ${socket.id}`);
    
    // Broadcast updated online users
    io.emit('online_users', Array.from(users.keys()));
  });

  // Call user
  socket.on('call_user', (data) => {
    const { to, offer, from, callerName, callType } = data;
    const receiverSocketId = users.get(to);
    
    if (receiverSocketId) {
      console.log(`Sending incoming_call from ${from} to ${to}`);
      io.to(receiverSocketId).emit('incoming_call', {
        from,
        offer,
        callerName,
        callType
      });
    } else {
      console.log(`Receiver ${to} is offline`);
      socket.emit('call_failed', { reason: 'User is offline' });
    }
  });

  // Accept call
  socket.on('accept_call', (data) => {
    const { to, answer } = data;
    const callerSocketId = users.get(to);
    
    if (callerSocketId) {
      console.log(`Call accepted by ${socket.id}, sending answer to ${to}`);
      io.to(callerSocketId).emit('call_accepted', { answer });
    }
  });

  // Reject call
  socket.on('reject_call', (data) => {
    const { to } = data;
    const callerSocketId = users.get(to);
    
    if (callerSocketId) {
      io.to(callerSocketId).emit('call_rejected');
    }
  });

  // End call
  socket.on('end_call', (data) => {
    const { to } = data;
    const otherUserSocketId = users.get(to);
    
    if (otherUserSocketId) {
      io.to(otherUserSocketId).emit('call_ended');
    }
  });

  // Ice candidates exchange
  socket.on('ice_candidate', (data) => {
    const { to, candidate } = data;
    const otherUserSocketId = users.get(to);
    
    if (otherUserSocketId) {
      io.to(otherUserSocketId).emit('ice_candidate', { candidate });
    }
  });

  socket.on('disconnect', () => {
    console.log('User disconnected:', socket.id);
    // Remove user from map
    for (let [userId, socketId] of users.entries()) {
      if (socketId === socket.id) {
        users.delete(userId);
        console.log(`User ${userId} removed`);
        io.emit('online_users', Array.from(users.keys()));
        break;
      }
    }
  });
});

const PORT = process.env.PORT || 5000;
server.listen(PORT, '0.0.0.0', () => {
  console.log(`Signaling server running on port ${PORT}`);
});
