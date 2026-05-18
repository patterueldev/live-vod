import 'dart:async';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'webrtc_service.dart';
import 'signaling_service.dart';
import 'logger_service.dart';

/// Real WebRTC service implementation with peer connection
class RealWebRTCService implements WebRTCService {
  final SignalingService signalingService;

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;
  bool _audioMuted = false;
  bool _videoMuted = false;

  final StreamController<Map<String, dynamic>> _iceCandidateController =
      StreamController.broadcast();

  RealWebRTCService({required this.signalingService});

  @override
  Future<void> initialize(String callId) async {
    try {
      log.d('[WebRTC] Initializing real WebRTC for call: $callId');

      await _ensureMediaPermissions();

      // Request permissions and get local stream.
      // Some iOS devices/simulators reject advanced constraints; fallback to
      // simpler defaults if needed.
      _localStream = await _createLocalStreamWithFallback();

      final videoTracks = _localStream?.getVideoTracks() ?? [];
      if (videoTracks.isEmpty) {
        throw Exception('No video track available from camera.');
      }

      for (final track in videoTracks) {
        track.enabled = true;
      }

      log.i('[WebRTC] Local stream obtained: ${_localStream?.id}');

      // Create peer connection
      final configuration = {
        'iceServers': [
          {
            'urls': ['stun:stun.l.google.com:19302'],
          },
          {
            'urls': ['stun:stun1.l.google.com:19302'],
          },
        ],
      };

      _peerConnection = await createPeerConnection(
        configuration,
        {
          'mandatory': {},
          'optional': [
            {'DtlsSrtpKeyAgreement': true},
          ],
        },
      );

      log.i('[WebRTC] Peer connection created');

      // Add local stream tracks to peer connection
      if (_localStream != null) {
        _localStream!.getTracks().forEach((track) async {
          await _peerConnection?.addTrack(track, _localStream!);
        });
      }

      // Handle ICE candidates
      _peerConnection?.onIceCandidate = (RTCIceCandidate candidate) {
        log.d('[WebRTC] New ICE candidate: ${candidate.candidate}');
        _iceCandidateController.add({
          'candidate': candidate.candidate,
          'sdpMLineIndex': candidate.sdpMLineIndex,
          'sdpMid': candidate.sdpMid,
        });

        // Send ICE candidate to peer via signaling
        signalingService.sendIceCandidate({
          'candidate': candidate.candidate,
          'sdpMLineIndex': candidate.sdpMLineIndex,
          'sdpMid': candidate.sdpMid,
        });
      };

      // Handle connection state changes
      _peerConnection?.onConnectionState = (RTCPeerConnectionState state) {
        log.d('[WebRTC] Peer connection state: $state');
      };

      // Handle ICE connection state changes
      _peerConnection?.onIceConnectionState = (RTCIceConnectionState state) {
        log.i('[WebRTC] ICE connection state: $state');
      };

      // Handle remote stream
      _peerConnection?.onTrack = (RTCTrackEvent event) {
        log.i('[WebRTC] Remote track received: ${event.track.kind}');
        if (event.streams.isNotEmpty) {
          _remoteStream = event.streams[0];
        }
      };

      // Listen to signaling events
      signalingService.onEvent(_handleSignalingEvent);

      log.i('[WebRTC] WebRTC initialization complete');
    } catch (e) {
      log.e('[WebRTC] Failed to initialize: $e');
      rethrow;
    }
  }

  Future<MediaStream> _createLocalStreamWithFallback() async {
    try {
      return await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {
          'facingMode': 'user',
          'width': {'ideal': 1280},
          'height': {'ideal': 720},
        }
      });
    } catch (e) {
      log.w('[WebRTC] Advanced camera constraints failed, trying fallback: $e');
      return navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': true,
      });
    }
  }

  Future<void> _ensureMediaPermissions() async {
    var cameraStatus = await Permission.camera.status;
    var micStatus = await Permission.microphone.status;

    if (!cameraStatus.isGranted) {
      cameraStatus = await Permission.camera.request();
    }

    if (!micStatus.isGranted) {
      micStatus = await Permission.microphone.request();
    }

    if (cameraStatus.isPermanentlyDenied || micStatus.isPermanentlyDenied) {
      throw Exception(
        'Camera/microphone permission permanently denied. Open iOS Settings > Live Vod and enable Camera + Microphone.',
      );
    }

    if (!cameraStatus.isGranted || !micStatus.isGranted) {
      throw Exception(
          'Camera/microphone permission denied. Please allow access when prompted.');
    }
  }

  void _handleSignalingEvent(String event, dynamic data) async {
    try {
      if (event == 'room-created') {
        // We're the caller — create an offer
        log.d('[WebRTC] Room created, creating offer');
        await _createAndSendOffer();
      } else if (event == 'room-joined') {
        // We're the callee — wait for offer from caller
        log.d('[WebRTC] Room joined, waiting for offer');
      } else if (event == 'peer-joined') {
        // Peer joined — create offer if we're in a room
        log.d('[WebRTC] Peer joined, creating offer');
        if (signalingService.currentRoomId != null) {
          await _createAndSendOffer();
        }
      } else if (event == 'offer') {
        // Received offer from peer
        log.d('[WebRTC] Received offer from peer');
        if (_peerConnection != null) {
          final rtcSessionDescription =
              RTCSessionDescription(data as String, 'offer');
          await _peerConnection!.setRemoteDescription(rtcSessionDescription);

          // Create answer
          await _createAndSendAnswer();
        }
      } else if (event == 'answer') {
        // Received answer from peer
        log.d('[WebRTC] Received answer from peer');
        if (_peerConnection != null) {
          final rtcSessionDescription =
              RTCSessionDescription(data as String, 'answer');
          await _peerConnection!.setRemoteDescription(rtcSessionDescription);
        }
      } else if (event == 'ice-candidate') {
        // Received ICE candidate
        if (_peerConnection != null && data is Map<String, dynamic>) {
          final candidate = RTCIceCandidate(
            data['candidate'] ?? '',
            data['sdpMid'],
            data['sdpMLineIndex'] ?? 0,
          );
          await _peerConnection!.addCandidate(candidate);
        }
      }
    } catch (e) {
      log.e('[WebRTC] Error handling signaling event: $e');
    }
  }

  Future<void> _createAndSendOffer() async {
    try {
      if (_peerConnection == null) {
        log.w('[WebRTC] Peer connection not initialized');
        return;
      }

      final offer = await _peerConnection!.createOffer();
      await _peerConnection!.setLocalDescription(offer);

      final sdp = offer.sdp;
      if (sdp != null) {
        await signalingService.sendOffer(sdp);
      }
    } catch (e) {
      log.e('[WebRTC] Failed to create/send offer: $e');
    }
  }

  Future<void> _createAndSendAnswer() async {
    try {
      if (_peerConnection == null) {
        log.w('[WebRTC] Peer connection not initialized');
        return;
      }

      final answer = await _peerConnection!.createAnswer();
      await _peerConnection!.setLocalDescription(answer);

      final sdp = answer.sdp;
      if (sdp != null) {
        await signalingService.sendAnswer(sdp);
      }
    } catch (e) {
      log.e('[WebRTC] Failed to create/send answer: $e');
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
    if (_peerConnection == null) return null;
    final offer = await _peerConnection!.createOffer();
    return offer.sdp;
  }

  @override
  Future<String?> createAnswer() async {
    if (_peerConnection == null) return null;
    final answer = await _peerConnection!.createAnswer();
    return answer.sdp;
  }

  @override
  Future<void> setLocalDescription(String sdp, String type) async {
    if (_peerConnection == null) return;
    final description = RTCSessionDescription(sdp, type);
    await _peerConnection!.setLocalDescription(description);
  }

  @override
  Future<void> setRemoteDescription(String sdp, String type) async {
    if (_peerConnection == null) return;
    final description = RTCSessionDescription(sdp, type);
    await _peerConnection!.setRemoteDescription(description);
  }

  @override
  Future<void> addIceCandidate(Map<String, dynamic> candidate) async {
    if (_peerConnection == null) return;
    final iceCandidate = RTCIceCandidate(
      candidate['candidate'] ?? '',
      candidate['sdpMid'],
      candidate['sdpMLineIndex'] ?? 0,
    );
    await _peerConnection!.addCandidate(iceCandidate);
  }

  @override
  Future<void> close() async {
    log.i('[WebRTC] Closing peer connection');
    _localStream?.getTracks().forEach((track) => track.stop());
    _remoteStream?.getTracks().forEach((track) => track.stop());
    await _peerConnection?.close();
    _peerConnection = null;
    _localStream = null;
    _remoteStream = null;
  }

  @override
  Stream<Map<String, dynamic>> get iceCandidateStream =>
      _iceCandidateController.stream;
}
