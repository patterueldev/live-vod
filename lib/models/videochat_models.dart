/// Enum representing the state of a video call
enum CallState {
  idle,
  connecting,
  connected,
  disconnected,
  error,
}

/// Model representing a chat message in a video call
class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.timestamp,
  });

  /// Convert ChatMessage to JSON for local storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// Create ChatMessage from JSON
  factory ChatMessage.fromJson(Map<String, dynamic> data) {
    return ChatMessage(
      id: data['id'] ?? '',
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? 'Unknown',
      text: data['text'] ?? '',
      timestamp: DateTime.tryParse(data['timestamp'] ?? '') ?? DateTime.now(),
    );
  }
}

/// Model representing a video call session
class VideoCallSession {
  final String callId;
  final String initiatorId;
  final String participantId;
  final DateTime startTime;
  final CallState status;
  final String? initiatorName;
  final String? participantName;

  VideoCallSession({
    required this.callId,
    required this.initiatorId,
    required this.participantId,
    required this.startTime,
    required this.status,
    this.initiatorName,
    this.participantName,
  });

  /// Convert to JSON for local storage
  Map<String, dynamic> toJson() {
    return {
      'callId': callId,
      'initiatorId': initiatorId,
      'participantId': participantId,
      'startTime': startTime.toIso8601String(),
      'status': status.toString(),
      'initiatorName': initiatorName,
      'participantName': participantName,
    };
  }

  /// Create from JSON
  factory VideoCallSession.fromJson(Map<String, dynamic> data) {
    return VideoCallSession(
      callId: data['callId'] ?? '',
      initiatorId: data['initiatorId'] ?? '',
      participantId: data['participantId'] ?? '',
      startTime: DateTime.tryParse(data['startTime'] ?? '') ?? DateTime.now(),
      status: _parseCallState(data['status'] ?? 'idle'),
      initiatorName: data['initiatorName'],
      participantName: data['participantName'],
    );
  }

  static CallState _parseCallState(String state) {
    return CallState.values.firstWhere(
      (e) => e.toString() == 'CallState.$state',
      orElse: () => CallState.idle,
    );
  }
}

