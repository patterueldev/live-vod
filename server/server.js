// server.js
const express = require('express');
const http = require('http');
const { Server } = require('socket.io');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: { origin: '*' }
});

io.on('connection', (socket) => {
  console.log('peer connected:', socket.id);

  socket.on('join', (roomId) => {
    const room = io.sockets.adapter.rooms.get(roomId);
    const numClients = room ? room.size : 0;

    if (numClients === 0) {
      socket.join(roomId);
      socket.emit('room-created'); // you're the caller
    } else if (numClients === 1) {
      socket.join(roomId);
      socket.emit('room-joined');  // you're the callee
      socket.to(roomId).emit('peer-joined'); // tell caller
    }
  });

  // Just forward — server doesn't touch these
  socket.on('offer', ({ roomId, sdp }) => {
    socket.to(roomId).emit('offer', sdp);
  });

  socket.on('answer', ({ roomId, sdp }) => {
    socket.to(roomId).emit('answer', sdp);
  });

  socket.on('ice-candidate', ({ roomId, candidate }) => {
    socket.to(roomId).emit('ice-candidate', candidate);
  });

  socket.on('disconnect', () => {
    console.log('peer disconnected:', socket.id);
  });
});

server.listen(3000, '0.0.0.0', () => {
  console.log('Signaling server running on port 3000');
});