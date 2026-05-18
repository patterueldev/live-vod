import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'logger_service.dart';

/// Callback for signaling events
typedef OnSignalingEvent = void Function(String event, dynamic data);

/// Service for managing WebRTC signaling via Socket.IO
class SignalingService {
  final String serverUrl;
  late IO.Socket _socket;
  OnSignalingEvent? _onEvent;
  String? _currentRoomId;
  bool _isConnected = false;

  SignalingService({required this.serverUrl});

  /// Connect to signaling server
  Future<void> connect() async {
    try {
      log.d('[Signaling] Connecting to server: $serverUrl');
      final connectedCompleter = Completer<void>();

      _socket = IO.io(serverUrl, <String, dynamic>{
        'transports': ['websocket'],
        'autoConnect': true,
        'reconnection': true,
        'reconnectionDelay': 1000,
        'reconnectionDelayMax': 5000,
        'reconnectionAttempts': 5,
      });

      // Connection events
      _socket.on('connect', (_) {
        log.i('[Signaling] Connected to server, socket ID: ${_socket.id}');
        _isConnected = true;
        _onEvent?.call('connected', _socket.id);
        if (!connectedCompleter.isCompleted) {
          connectedCompleter.complete();
        }
      });

      _socket.on('connect_error', (error) {
        log.e('[Signaling] Connect error: $error');
        if (!connectedCompleter.isCompleted) {
          connectedCompleter
              .completeError(Exception('Failed to connect: $error'));
        }
      });

      _socket.on('disconnect', (_) {
        log.w('[Signaling] Disconnected from server');
        _isConnected = false;
        _onEvent?.call('disconnected', null);
      });

      // Room events
      _socket.on('room-created', (_) {
        log.i('[Signaling] Room created (you are the caller)');
        _onEvent?.call('room-created', null);
      });

      _socket.on('room-joined', (_) {
        log.i('[Signaling] Room joined (you are the callee)');
        _onEvent?.call('room-joined', null);
      });

      _socket.on('peer-joined', (_) {
        log.i('[Signaling] Peer joined the room');
        _onEvent?.call('peer-joined', null);
      });

      // SDP and ICE events
      _socket.on('offer', (data) {
        log.d('[Signaling] Received offer');
        _onEvent?.call('offer', data);
      });

      _socket.on('answer', (data) {
        log.d('[Signaling] Received answer');
        _onEvent?.call('answer', data);
      });

      _socket.on('ice-candidate', (data) {
        log.d('[Signaling] Received ICE candidate');
        _onEvent?.call('ice-candidate', data);
      });

      // Wait for connection to establish
      await connectedCompleter.future.timeout(const Duration(seconds: 5));
    } catch (e) {
      log.e('[Signaling] Failed to connect: $e');
      rethrow;
    }
  }

  /// Join a room
  Future<void> joinRoom(String roomId) async {
    try {
      _currentRoomId = roomId;
      log.i('[Signaling] Joining room: $roomId');
      _socket.emit('join', roomId);
    } catch (e) {
      log.e('[Signaling] Failed to join room: $e');
      rethrow;
    }
  }

  /// Send SDP offer
  Future<void> sendOffer(String sdp) async {
    try {
      if (_currentRoomId == null) {
        throw Exception('Not in a room');
      }
      log.d('[Signaling] Sending offer');
      _socket.emit('offer', {
        'roomId': _currentRoomId,
        'sdp': sdp,
      });
    } catch (e) {
      log.e('[Signaling] Failed to send offer: $e');
      rethrow;
    }
  }

  /// Send SDP answer
  Future<void> sendAnswer(String sdp) async {
    try {
      if (_currentRoomId == null) {
        throw Exception('Not in a room');
      }
      log.d('[Signaling] Sending answer');
      _socket.emit('answer', {
        'roomId': _currentRoomId,
        'sdp': sdp,
      });
    } catch (e) {
      log.e('[Signaling] Failed to send answer: $e');
      rethrow;
    }
  }

  /// Send ICE candidate
  Future<void> sendIceCandidate(Map<String, dynamic> candidate) async {
    try {
      if (_currentRoomId == null) {
        throw Exception('Not in a room');
      }
      _socket.emit('ice-candidate', {
        'roomId': _currentRoomId,
        'candidate': candidate,
      });
    } catch (e) {
      log.e('[Signaling] Failed to send ICE candidate: $e');
      // Don't rethrow for ICE candidates — some may fail to send
    }
  }

  /// Listen to signaling events
  void onEvent(OnSignalingEvent callback) {
    _onEvent = callback;
  }

  /// Get connection status
  bool get isConnected => _isConnected;

  /// Get current room ID
  String? get currentRoomId => _currentRoomId;

  /// Disconnect from server
  Future<void> disconnect() async {
    try {
      log.i('[Signaling] Disconnecting from server');
      _socket.disconnect();
      _isConnected = false;
    } catch (e) {
      log.e('[Signaling] Error during disconnect: $e');
    }
  }
}
