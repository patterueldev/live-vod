import 'package:flutter_webrtc/flutter_webrtc.dart';

/// Abstract WebRTC service interface
abstract class WebRTCService {
  /// Initialize WebRTC service and request permissions
  Future<void> initialize(String callId);

  /// Get local media stream (camera + microphone)
  MediaStream? getLocalStream();

  /// Get remote peer's media stream
  MediaStream? getRemoteStream();

  /// Mute audio (local only)
  Future<void> setAudioMuted(bool muted);

  /// Mute video (local only)
  Future<void> setVideoMuted(bool muted);

  /// Check if audio is muted
  bool get isAudioMuted;

  /// Check if video is muted
  bool get isVideoMuted;

  /// Create SDP offer (initiator side)
  Future<String?> createOffer();

  /// Create SDP answer (responder side)
  Future<String?> createAnswer();

  /// Set local description (offer or answer)
  Future<void> setLocalDescription(String sdp, String type);

  /// Set remote description (peer's offer or answer)
  Future<void> setRemoteDescription(String sdp, String type);

  /// Add ICE candidate
  Future<void> addIceCandidate(Map<String, dynamic> candidate);

  /// Close the connection and cleanup
  Future<void> close();

  /// Stream of ICE candidates (for signaling)
  Stream<Map<String, dynamic>> get iceCandidateStream;
}
