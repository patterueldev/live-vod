class Clip {
  final String id;
  final String title;
  final String thumbnailUrl;
  final int durationSeconds;
  final DateTime uploadedAt;

  Clip({
    required this.id,
    required this.title,
    required this.thumbnailUrl,
    required this.durationSeconds,
    required this.uploadedAt,
  });
}

class Channel {
  final String id;
  final String name;
  final String liveUrl;
  final List<Clip> clips;

  Channel({
    required this.id,
    required this.name,
    required this.liveUrl,
    required this.clips,
  });
}
