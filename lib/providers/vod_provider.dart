import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/vod_models.dart';

// Mock data - 10 channels with clips
final _mockChannels = [
  Channel(
    id: 'abc123',
    name: 'ABC-123',
    liveUrl: 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8',
    clips: [
      Clip(
        id: 'abc-clip-1',
        title: 'Morning News Highlight',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=ABC+Clip+1',
        durationSeconds: 480,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      Clip(
        id: 'abc-clip-2',
        title: 'Sports Update',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=ABC+Clip+2',
        durationSeconds: 360,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 5)),
      ),
      Clip(
        id: 'abc-clip-3',
        title: 'Weather Report',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=ABC+Clip+3',
        durationSeconds: 240,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 8)),
      ),
    ],
  ),
  Channel(
    id: 'gmp',
    name: 'GMP',
    liveUrl: 'https://rbmn-live.akamaized.net/hls/live/590964/BoRB-AT/master.m3u8',
    clips: [
      Clip(
        id: 'gmp-clip-1',
        title: 'Celebrity Interview',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=GMP+Clip+1',
        durationSeconds: 600,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      Clip(
        id: 'gmp-clip-2',
        title: 'Behind the Scenes',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=GMP+Clip+2',
        durationSeconds: 420,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 7)),
      ),
    ],
  ),
  Channel(
    id: 'rpm',
    name: 'RPM',
    liveUrl: 'http://sample.vodobox.net/skate_phantom_flex_4k/skate_phantom_flex_4k.m3u8',
    clips: [
      Clip(
        id: 'rpm-clip-1',
        title: 'Racing Highlights',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=RPM+Clip+1',
        durationSeconds: 900,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      Clip(
        id: 'rpm-clip-2',
        title: 'Driver Interview',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=RPM+Clip+2',
        durationSeconds: 540,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 6)),
      ),
    ],
  ),
  Channel(
    id: 'tv67',
    name: 'TV67',
    liveUrl: 'https://devimages.apple.com.edgekey.net/streaming/examples/bipbop_16x9/bipbop_16x9_variant.m3u8',
    clips: [
      Clip(
        id: 'tv67-clip-1',
        title: 'Evening Drama Special',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=TV67+Clip+1',
        durationSeconds: 1200,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 4)),
      ),
      Clip(
        id: 'tv67-clip-2',
        title: 'Comedy Moments',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=TV67+Clip+2',
        durationSeconds: 360,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 9)),
      ),
    ],
  ),
  Channel(
    id: 'nat-discovery',
    name: 'National Discovery',
    liveUrl: 'https://flipfit-cdn.akamaized.net/flip_hls/664ce52bd6fcda001911a88c-8f1c4d/video_h1.m3u8',
    clips: [
      Clip(
        id: 'natd-clip-1',
        title: 'Wildlife Documentary',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Discovery+Clip+1',
        durationSeconds: 1500,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 12)),
      ),
      Clip(
        id: 'natd-clip-2',
        title: 'Nature Exploration',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Discovery+Clip+2',
        durationSeconds: 800,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 18)),
      ),
    ],
  ),
  Channel(
    id: 'nhn-world',
    name: 'NHN World',
    liveUrl: 'http://walterebert.com/playground/video/hls/sintel-trailer.m3u8',
    clips: [
      Clip(
        id: 'nhn-clip-1',
        title: 'Global News',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=NHN+Clip+1',
        durationSeconds: 420,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      Clip(
        id: 'nhn-clip-2',
        title: 'International Stories',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=NHN+Clip+2',
        durationSeconds: 600,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 8)),
      ),
      Clip(
        id: 'nhn-clip-3',
        title: 'Cultural Segment',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=NHN+Clip+3',
        durationSeconds: 480,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 14)),
      ),
    ],
  ),
  Channel(
    id: 'geography',
    name: 'Geography Channel',
    liveUrl: 'https://flipfit-cdn.akamaized.net/flip_hls/663e5a1542cd740019b97dfa-ccf0e6/video_h1.m3u8',
    clips: [
      Clip(
        id: 'geo-clip-1',
        title: 'World Landmarks',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Geography+Clip+1',
        durationSeconds: 1080,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 5)),
      ),
      Clip(
        id: 'geo-clip-2',
        title: 'Travel Adventures',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Geography+Clip+2',
        durationSeconds: 720,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 11)),
      ),
    ],
  ),
  Channel(
    id: 'dismay',
    name: 'Dismay Channel',
    liveUrl: 'https://d1gnaphp93fop2.cloudfront.net/videos/multiresolution/rendition_new10.m3u8',
    clips: [
      Clip(
        id: 'dis-clip-1',
        title: 'Classic Cartoons',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Dismay+Clip+1',
        durationSeconds: 1500,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      Clip(
        id: 'dis-clip-2',
        title: 'Animated Adventures',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Dismay+Clip+2',
        durationSeconds: 1200,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 10)),
      ),
      Clip(
        id: 'dis-clip-3',
        title: 'Family Fun',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Dismay+Clip+3',
        durationSeconds: 900,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 16)),
      ),
    ],
  ),
  Channel(
    id: 'nick-legion',
    name: 'Nick Legion',
    liveUrl: 'http://playertest.longtailvideo.com/adaptive/wowzaid3/playlist.m3u8',
    clips: [
      Clip(
        id: 'nick-clip-1',
        title: 'Action Series',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Nick+Clip+1',
        durationSeconds: 1350,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      Clip(
        id: 'nick-clip-2',
        title: 'Kid Comedy',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Nick+Clip+2',
        durationSeconds: 600,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 7)),
      ),
    ],
  ),
  Channel(
    id: 'anime-man',
    name: 'Anime Man',
    liveUrl: 'https://flipfit-cdn.akamaized.net/flip_hls/664d87dfe8e47500199ee49e-dbd56b/video_h1.m3u8',
    clips: [
      Clip(
        id: 'anime-clip-1',
        title: 'Anime Marathon',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Anime+Clip+1',
        durationSeconds: 2700,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 4)),
      ),
      Clip(
        id: 'anime-clip-2',
        title: 'Manga Adaptations',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Anime+Clip+2',
        durationSeconds: 1500,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 9)),
      ),
      Clip(
        id: 'anime-clip-3',
        title: 'Behind the Anime',
        thumbnailUrl: 'https://via.placeholder.com/400x300?text=Anime+Clip+3',
        durationSeconds: 900,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 15)),
      ),
    ],
  ),
];

/// Provider that returns the list of channels
final channelsProvider = Provider<List<Channel>>((ref) {
  return _mockChannels;
});
