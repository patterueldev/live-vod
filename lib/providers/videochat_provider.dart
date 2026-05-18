import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../models/videochat_models.dart';
import '../services/webrtc_service.dart';
import '../services/webrtc_service_real.dart';
import '../services/signaling_service.dart';
import '../services/logger_service.dart';

/// Provider for signaling server URL
final signalingServerUrlProvider = StateProvider<String>((ref) {
  // Default to local network server (update IP if running on different host)
  return 'http://thursday.local:3000';
});

/// Provider for signaling service instance
final signalingServiceProvider = Provider<SignalingService>((ref) {
  final serverUrl = ref.watch(signalingServerUrlProvider);
  log.d('[Provider] Creating SignalingService with URL: $serverUrl');
  return SignalingService(serverUrl: serverUrl);
});

/// Provider for WebRTC service instance with real peer connection
final webrtcServiceProvider = Provider<WebRTCService>((ref) {
  final signalingService = ref.watch(signalingServiceProvider);
  log.d('[Provider] Creating real WebRTC service');
  return RealWebRTCService(signalingService: signalingService);
});

/// State notifier for managing call state
class CallStateNotifier extends StateNotifier<CallState> {
  final WebRTCService _webrtcService;
  final SignalingService _signalingService;

  CallStateNotifier(this._webrtcService, this._signalingService)
      : super(CallState.idle);

  Future<void> startCall(String roomId) async {
    state = CallState.connecting;
    try {
      // Connect to signaling server if not already connected
      if (!_signalingService.isConnected) {
        await _signalingService.connect();
      }

      // Initialize WebRTC first so signaling callbacks are registered
      // before room events (room-created/peer-joined) are emitted.
      await _webrtcService.initialize(roomId);

      // Join the room after WebRTC init is ready.
      await _signalingService.joinRoom(roomId);

      state = CallState.connected;
      log.i('[CallState] Call started in room: $roomId');
    } catch (e) {
      state = CallState.error;
      log.e('[CallState] Failed to start call: $e');
      rethrow;
    }
  }

  Future<void> endCall() async {
    try {
      await _webrtcService.close();
      await _signalingService.disconnect();
      state = CallState.disconnected;
      log.i('[CallState] Call ended');
    } catch (e) {
      state = CallState.error;
      log.e('[CallState] Failed to end call: $e');
      rethrow;
    }
  }

  void setError() {
    state = CallState.error;
  }
}

/// Provider for call state management
final callStateProvider =
    StateNotifierProvider<CallStateNotifier, CallState>((ref) {
  final webrtc = ref.watch(webrtcServiceProvider);
  final signaling = ref.watch(signalingServiceProvider);
  return CallStateNotifier(webrtc, signaling);
});

/// Provider for local media stream
final localStreamProvider = StreamProvider<MediaStream?>((ref) async* {
  final webrtc = ref.watch(webrtcServiceProvider);
  final callState = ref.watch(callStateProvider);

  yield webrtc.getLocalStream();

  if (callState == CallState.connecting || callState == CallState.connected) {
    while (true) {
      await Future.delayed(const Duration(milliseconds: 400));
      yield webrtc.getLocalStream();
    }
  }
});

/// Provider for remote media stream
final remoteStreamProvider = StreamProvider<MediaStream?>((ref) async* {
  final webrtc = ref.watch(webrtcServiceProvider);
  final callState = ref.watch(callStateProvider);

  yield webrtc.getRemoteStream();

  if (callState == CallState.connecting || callState == CallState.connected) {
    while (true) {
      await Future.delayed(const Duration(milliseconds: 400));
      yield webrtc.getRemoteStream();
    }
  }
});

/// Provider for audio muted state
final audioMutedProvider = StateProvider<bool>((ref) => false);

/// Provider for video muted state
final videoMutedProvider = StateProvider<bool>((ref) => false);

/// Provider for connection status display text and color
final connectionStatusProvider = Provider<({String text, String color})>((ref) {
  final callState = ref.watch(callStateProvider);

  return switch (callState) {
    CallState.idle => (text: 'Idle', color: '#808080'),
    CallState.connecting => (text: 'Connecting...', color: '#FFA500'),
    CallState.connected => (text: 'Connected ✓', color: '#00AA00'),
    CallState.disconnected => (text: 'Disconnected', color: '#FF0000'),
    CallState.error => (text: 'Connection Error', color: '#FF0000'),
  };
});

/// Provider for current room ID (replaces peerId)
final currentRoomIdProvider = StateProvider<String?>((ref) => null);

/// Provider for current call ID (same as room ID for compatibility)
final currentCallIdProvider = StateProvider<String?>((ref) => null);

/// Provider for current user ID (from auth provider)
final currentUserIdProvider = StateProvider<String?>((ref) => null);

/// Provider for current user name
final currentUserNameProvider = StateProvider<String?>((ref) => null);
