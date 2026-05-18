import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:go_router/go_router.dart';
import '../models/videochat_models.dart';
import '../providers/videochat_provider.dart';
import '../widgets/video_renderer_widget.dart';
import '../services/logger_service.dart';

/// Video chat screen with WebRTC peer connection and chat
class VideoChatScreen extends ConsumerStatefulWidget {
  /// Room ID for the video call (from signaling server)
  final String? roomId;

  /// Optional peer name for display
  final String? peerName;

  /// Optional signaling server URL (defaults to provider value)
  final String? serverUrl;

  /// Legacy: peerId (will be treated as roomId for backward compatibility)
  final String? peerId;

  const VideoChatScreen({
    super.key,
    this.roomId,
    this.peerId,
    this.peerName,
    this.serverUrl,
  });

  @override
  ConsumerState<VideoChatScreen> createState() => _VideoChatScreenState();
}

class _VideoChatScreenState extends ConsumerState<VideoChatScreen> {
  static const String _defaultRoomId = 'live-vod-default-room';
  bool _showEndCallDialog = false;
  bool _isChatMode = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initializeCall();
    });
    // Lock device orientation to portrait only
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
  }

  void _initializeCall() async {
    try {
      final hasPermissions = await _ensureVideoPermissionsForCall();
      if (!hasPermissions) return;

      // Determine room ID (support both new roomId and legacy peerId)
      final effectiveRoomId = widget.roomId ?? widget.peerId ?? _defaultRoomId;

      final currentUser = FirebaseAuth.instance.currentUser;
      final effectiveUserId = currentUser?.uid;
      final effectiveUserName =
          currentUser?.displayName?.trim().isNotEmpty == true
              ? currentUser!.displayName!
              : (currentUser?.email ?? 'User');

      // Set server URL if provided
      if (widget.serverUrl != null) {
        ref.read(signalingServerUrlProvider.notifier).state = widget.serverUrl!;
      }

      // Set room ID and peer name in providers
      ref.read(currentRoomIdProvider.notifier).state = effectiveRoomId;
      ref.read(currentCallIdProvider.notifier).state = effectiveRoomId;
      ref.read(currentUserIdProvider.notifier).state = effectiveUserId;
      ref.read(currentUserNameProvider.notifier).state = effectiveUserName;

      log.i('[VideoChatScreen] Initializing call in room: $effectiveRoomId');

      // Start the call (this connects to signaling server and joins room)
      await ref.read(callStateProvider.notifier).startCall(effectiveRoomId);
    } catch (e) {
      log.e('[VideoChatScreen] Error initializing call: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error starting video call: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<bool> _ensureVideoPermissionsForCall() async {
    var cameraStatus = await Permission.camera.status;
    var micStatus = await Permission.microphone.status;

    if (!cameraStatus.isGranted) {
      cameraStatus = await Permission.camera.request();
    }
    if (!micStatus.isGranted) {
      micStatus = await Permission.microphone.request();
    }

    if (cameraStatus.isGranted && micStatus.isGranted) {
      return true;
    }

    if (!mounted) return false;

    final shouldOpenSettings = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Camera And Microphone Required'),
            content: const Text(
              'Video chat requires camera and microphone access. Please enable both permissions in Settings.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Open Settings'),
              ),
            ],
          ),
        ) ??
        false;

    if (shouldOpenSettings) {
      await openAppSettings();
    }

    return false;
  }

  Future<void> _endCall() async {
    try {
      await ref.read(callStateProvider.notifier).endCall();
      if (mounted) {
        context.pop();
      }
    } catch (e) {
      log.e('[VideoChatScreen] Error ending call: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error ending call: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    // Reset device orientation to default
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    // Cleanup is handled by Riverpod providers
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localStream = ref.watch(localStreamProvider);
    final remoteStream = ref.watch(remoteStreamProvider);
    final callState = ref.watch(callStateProvider);
    final connectionStatus = ref.watch(connectionStatusProvider);
    final audioMuted = ref.watch(audioMutedProvider);
    final videoMuted = ref.watch(videoMutedProvider);
    final peerName = widget.peerName ?? 'User';

    return WillPopScope(
      onWillPop: () async {
        if (callState == CallState.connected) {
          setState(() => _showEndCallDialog = true);
          return false;
        }
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Video Chat - $peerName'),
          elevation: 0,
          backgroundColor: Colors.grey[900],
          actions: [
            // Audio mute toggle
            IconButton(
              icon: Icon(
                audioMuted ? Icons.mic_off : Icons.mic,
                color: audioMuted ? Colors.red : Colors.white,
              ),
              onPressed: () async {
                final newState = !audioMuted;
                ref.read(audioMutedProvider.notifier).state = newState;
                await ref.read(webrtcServiceProvider).setAudioMuted(newState);
              },
            ),

            // Video mute toggle
            IconButton(
              icon: Icon(
                videoMuted ? Icons.videocam_off : Icons.videocam,
                color: videoMuted ? Colors.red : Colors.white,
              ),
              onPressed: () async {
                final newState = !videoMuted;
                ref.read(videoMutedProvider.notifier).state = newState;
                await ref.read(webrtcServiceProvider).setVideoMuted(newState);
              },
            ),

            // Chat mode toggle
            IconButton(
              icon: Icon(
                _isChatMode ? Icons.videocam : Icons.chat_bubble,
                color: Colors.white,
              ),
              tooltip: _isChatMode ? 'Back To Video' : 'Chat Mode',
              onPressed: () {
                setState(() {
                  _isChatMode = !_isChatMode;
                });
              },
            ),

            // End call button
            IconButton(
              icon: const Icon(Icons.call_end, color: Colors.red),
              onPressed: () => setState(() => _showEndCallDialog = true),
            ),
          ],
        ),
        body: _isChatMode
            ? Container(
                color: Colors.black,
                alignment: Alignment.center,
                child: const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text(
                    'Chat mode is disabled for now.\nWe will add a dedicated chat UI here later.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ),
              )
            : Stack(
                children: [
                  // Main video area (remote video)
                  remoteStream.when(
                    data: (stream) => VideoRendererWidget(
                      mediaStream: stream,
                      isLocalVideo: false,
                      fit: BoxFit.fitWidth,
                    ),
                    loading: () => Container(
                      color: Colors.black,
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, stack) => Container(
                      color: Colors.black,
                      child: Center(
                        child: Text(
                          'Error: $error',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),

                  // Local video (picture-in-picture, top-right corner)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Container(
                      width: 120,
                      height: 160,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 2),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.5),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: localStream.when(
                        data: (stream) => VideoRendererWidget(
                          mediaStream: stream,
                          isLocalVideo: true,
                          width: 120,
                          height: 160,
                          fit: BoxFit.cover,
                        ),
                        loading: () => Container(
                          color: Colors.grey[800],
                          child: const Center(
                            child: Icon(
                              Icons.videocam,
                              color: Colors.white54,
                              size: 32,
                            ),
                          ),
                        ),
                        error: (error, stack) => Container(
                          color: Colors.grey[800],
                          child: Center(
                            child: Text(
                              'Error',
                              style: TextStyle(
                                  color: Colors.grey[400], fontSize: 12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Connection status badge (bottom-left)
                  Positioned(
                    bottom: 80,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _parseColor(connectionStatus.color),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _parseColor(connectionStatus.color),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            connectionStatus.text,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // End call confirmation dialog
                  if (_showEndCallDialog)
                    Dialog(
                      backgroundColor: Colors.transparent,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'End Call?',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Are you sure you want to end the video call?',
                              style: TextStyle(
                                color: Colors.grey,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.grey[700],
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                  ),
                                  onPressed: () => setState(
                                      () => _showEndCallDialog = false),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                  ),
                                  onPressed: _endCall,
                                  child: const Text('End Call'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Color _parseColor(String hexColor) {
    hexColor = hexColor.replaceAll('#', '');
    return Color(int.parse(hexColor, radix: 16) + 0xFF000000);
  }
}
