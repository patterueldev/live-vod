import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

/// Widget for rendering video streams (local or remote)
class VideoRendererWidget extends StatefulWidget {
  final MediaStream? mediaStream;
  final bool isLocalVideo;
  final double? width;
  final double? height;
  final BoxFit fit;

  const VideoRendererWidget({
    super.key,
    required this.mediaStream,
    this.isLocalVideo = false,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  State<VideoRendererWidget> createState() => _VideoRendererWidgetState();
}

class _VideoRendererWidgetState extends State<VideoRendererWidget> {
  late RTCVideoRenderer _renderer;

  @override
  void initState() {
    super.initState();
    _initializeRenderer();
  }

  void _initializeRenderer() async {
    _renderer = RTCVideoRenderer();
    await _renderer.initialize();
    if (widget.mediaStream != null) {
      _renderer.srcObject = widget.mediaStream!;
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(VideoRendererWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaStream != widget.mediaStream) {
      if (widget.mediaStream != null) {
        _renderer.srcObject = widget.mediaStream!;
      }
    }
  }

  @override
  void dispose() {
    _renderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // If no media stream, show placeholder
    if (widget.mediaStream == null) {
      return Container(
        width: widget.width,
        height: widget.height,
        color: Colors.black,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              widget.isLocalVideo ? Icons.videocam : Icons.person,
              size: 48,
              color: Colors.white54,
            ),
            const SizedBox(height: 8),
            Text(
              widget.isLocalVideo
                  ? 'Initializing Camera...'
                  : 'Waiting for peer...',
              style: const TextStyle(color: Colors.white54),
            ),
          ],
        ),
      );
    }

    // Render the actual video stream using RTCVideoView
    return Container(
      width: widget.width,
      height: widget.height,
      color: Colors.black,
      child: RTCVideoView(
        _renderer,
        mirror: widget.isLocalVideo, // Mirror local video for self-view
        objectFit: widget.fit == BoxFit.cover
            ? RTCVideoViewObjectFit.RTCVideoViewObjectFitCover
            : RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
      ),
    );
  }
}
