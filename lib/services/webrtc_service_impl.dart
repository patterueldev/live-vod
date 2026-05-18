import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'webrtc_service.dart';
import 'logger_service.dart';

/// Mock implementation of WebRTCService for testing UI without full WebRTC backend
/// Real implementation would use RTCPeerConnection, RTCIceServer, etc.
class MockWebRTCService implements WebRTCService {
  MediaStream? _localStream;
  MediaStream? _remoteStream;
  bool _audioMuted = false;
  bool _videoMuted = false;
  final List<Map<String, dynamic>> _iceCandidates = [];

  @override
  Future<void> initialize(String callId) async {
    log.d('[WebRTC] Initializing mock WebRTC service for call: $callId');

    try {
      // Request permissions and get local stream
      final hasPermissions = await _requestPermissions();
      if (!hasPermissions) {
        log.w('[WebRTC] Permission denied for camera/microphone');
        throw Exception('Camera/microphone permissions denied');
      }

      // Create local media stream (camera + microphone)
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {
          'facingMode': 'user',
          'width': {'ideal': 1280},
          'height': {'ideal': 720},
        }
      });

      log.i('[WebRTC] Local stream initialized: ${_localStream?.id}');

      // Simulate receiving remote stream after a delay
      // In real implementation, this would come from peer via signaling
      Future.delayed(const Duration(seconds: 2), () {
        log.i('[WebRTC] Simulating remote stream arrival');
        // Remote stream would be set by receiving peer's SDP
      });
    } catch (e) {
      log.e('[WebRTC] Failed to initialize: $e');
      rethrow;
    }
  }

  @override
  MediaStream? getLocalStream() => _localStream;

  @override
  MediaStream? getRemoteStream() => _remoteStream;

  @override
  Future<void> setAudioMuted(bool muted) async {
    _audioMuted = muted;
    _localStream?.getAudioTracks().forEach((track) {
      track.enabled = !muted;
    });
    log.d('[WebRTC] Audio muted: $muted');
  }

  @override
  Future<void> setVideoMuted(bool muted) async {
    _videoMuted = muted;
    _localStream?.getVideoTracks().forEach((track) {
      track.enabled = !muted;
    });
    log.d('[WebRTC] Video muted: $muted');
  }

  @override
  bool get isAudioMuted => _audioMuted;

  @override
  bool get isVideoMuted => _videoMuted;

  @override
  Future<String?> createOffer() async {
    log.d('[WebRTC] Creating SDP offer (mock)');
    // In real implementation, would call peerConnection.createOffer()
    return 'mock-offer-${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Future<String?> createAnswer() async {
    log.d('[WebRTC] Creating SDP answer (mock)');
    // In real implementation, would call peerConnection.createAnswer()
    return 'mock-answer-${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Future<void> setLocalDescription(String sdp, String type) async {
    log.d('[WebRTC] Setting local description: $type');
    // In real implementation, would call peerConnection.setLocalDescription()
  }

  @override
  Future<void> setRemoteDescription(String sdp, String type) async {
    log.d('[WebRTC] Setting remote description: $type');
    // In real implementation, would call peerConnection.setRemoteDescription()
  }

  @override
  Future<void> addIceCandidate(Map<String, dynamic> candidate) async {
    log.d('[WebRTC] Adding ICE candidate');
    _iceCandidates.add(candidate);
    // In real implementation, would call peerConnection.addCandidate()
  }

  @override
  Future<void> close() async {
    log.i('[WebRTC] Closing WebRTC service');
    _localStream?.getTracks().forEach((track) => track.stop());
    _remoteStream?.getTracks().forEach((track) => track.stop());
    _localStream = null;
    _remoteStream = null;
  }

  @override
  Stream<Map<String, dynamic>> get iceCandidateStream {
    // In real implementation, would stream ICE candidates from peerConnection
    return Stream.empty();
  }

  Future<bool> _requestPermissions() async {
    // Check permissions using permission_handler
    // For now, assume granted (would need to implement in real app)
    log.d('[WebRTC] Requesting camera and microphone permissions');
    return true;
  }
}
