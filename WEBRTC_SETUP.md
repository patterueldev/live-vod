# WebRTC Signaling Integration Guide

## Quick Start

### 1. Start the Signaling Server

```bash
cd /Users/pat/Projects/PAT/live-vod/server
npm install  # Already done
node server.js
```

Server will run on `http://localhost:3000` (or `http://0.0.0.0:3000`)

### 2. Connect Flutter App to Signaling Server

**Default Configuration:**
- Server URL: `http://192.168.1.100:3000`
- Change IP address in `lib/providers/videochat_provider.dart` line 4 to your server's local IP

To find your server IP:
```bash
# On macOS/Linux
ifconfig | grep "inet " | grep -v 127.0.0.1

# On Windows
ipconfig
```

### 3. Navigate to Video Chat

From Dashboard → Menu → Video Chat, or:
```dart
context.push('/video-chat?roomId=test-room-123');
```

Query parameters:
- `roomId`: Room ID for the call (required)
- `peerName`: Display name for peer (optional)
- `serverUrl`: Override default signaling server URL (optional)

### 4. Test Two-Device Call

**Device 1 (Caller):**
```
Navigate to /video-chat?roomId=test-room&peerName=Alice
```

**Device 2 (Callee):**
```
Navigate to /video-chat?roomId=test-room&peerName=Bob
```

Both devices will:
1. Connect to signaling server
2. Join the same room
3. First device (Caller) creates WebRTC offer
4. Second device (Callee) creates answer
5. Exchange ICE candidates
6. Establish peer connection
7. Video stream flows directly P2P

## Architecture

```
┌─────────────────┐         Socket.IO          ┌─────────────────┐
│ Flutter App 1   │◄───────Signaling─────────►│ Node.js Server  │
│ (WebRTC Client) │                            │ (Signaling Only)│
└─────────────────┘                            └─────────────────┘
         △                                              △
         │                                              │
         │  WebRTC Peer Connection                     │
         │  (Direct P2P, no server involvement)        │
         │                                              │
┌────────▼─────────────────────────────────────────────▼────────┐
│                                                                 │
│  Audio/Video Streams flow directly between peers              │
│  (Server only handles signaling for offer/answer/ICE)         │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

## Signaling Flow

1. **Room Created** (Caller joins first)
   - Flask app creates offer
   - Sends SDP offer via Socket.IO

2. **Room Joined** (Callee joins)
   - Callee receives offer
   - Creates answer SDP
   - Sends answer back via Socket.IO

3. **ICE Candidates**
   - Both peers exchange ICE candidates
   - Server forwards candidates peer-to-peer
   - Connection establishes when candidates match

4. **Connected**
   - Peer connection established
   - Video/audio stream flows directly P2P
   - Chat messages also flow P2P (or via server if desired)

## Implementation Details

### Real WebRTC Service (`webrtc_service_real.dart`)
- Uses `flutter_webrtc` for peer connection
- Handles SDP offer/answer creation
- Manages ICE candidate exchange
- Notifies signaling service of local candidates
- Listens to signaling events for remote SDP/candidates

### Signaling Service (`signaling_service.dart`)
- Manages Socket.IO connection to server
- Emits/receives room join events
- Forwards SDP and ICE candidates
- Handles connection state

### State Management (`videochat_provider.dart`)
- `signalingServiceProvider`: Socket.IO connection
- `webrtcServiceProvider`: Peer connection
- `callStateProvider`: Call lifecycle (connecting → connected → disconnected)
- Auto-handles caller vs. callee role based on room-created/room-joined events

## Troubleshooting

### "Connection refused" or "Network error"
- Check server is running: `ps aux | grep "node server.js"`
- Verify correct IP address in provider
- Check firewall allows port 3000
- Ensure devices on same network

### "Waiting for peer..." (remote video never appears)
- Ensure both devices in same room ID
- Check WebRTC permissions granted on device
- Verify ICE candidates being exchanged (check logs)
- Check `flutter run -v` for detailed output

### "Permission denied" for camera/mic
- Grant camera/microphone permissions on device
- On Android: Check `android/app/src/main/AndroidManifest.xml` has permissions
- On iOS: Check `ios/Runner/Info.plist` has privacy descriptions

### Signaling server connection drops
- Socket.IO auto-reconnects after 1000ms
- Check server logs for errors
- Verify network stability

## Advanced Configuration

### TURN Server (for NAT/Firewall)
If P2P fails due to NAT, add TURN server to configuration:

```dart
// In webrtc_service_real.dart, update iceServers
final configuration = {
  'iceServers': [
    {'urls': ['stun:stun.l.google.com:19302']},
    {
      'urls': ['turn:turnserver.example.com:3478'],
      'username': 'user',
      'credential': 'pass',
    },
  ],
};
```

### Custom Signaling Logic
To modify signaling, edit:
- Server: `/Users/pat/Projects/PAT/live-vod/server/server.js`
- Client: `lib/services/signaling_service.dart` and `lib/services/webrtc_service_real.dart`

## Production Checklist

- [ ] Use secure WebSocket (wss://) in production
- [ ] Deploy signaling server to cloud
- [ ] Add STUN/TURN servers for NAT traversal
- [ ] Implement proper room/session management
- [ ] Add authentication to signaling events
- [ ] Monitor and log WebRTC connection metrics
- [ ] Handle peer disconnect gracefully
- [ ] Implement call recording if needed
- [ ] Add UI for displaying connection quality
