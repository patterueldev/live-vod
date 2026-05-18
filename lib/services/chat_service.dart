import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/videochat_models.dart';
import 'logger_service.dart';

/// Service for managing chat messages in video calls using local storage
class ChatService {
  static const String _messagesKeyPrefix = 'chat_messages_';

  /// Send a chat message (save to local storage)
  Future<void> sendMessage({
    required String callId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    try {
      final message = ChatMessage(
        id: '${DateTime.now().millisecondsSinceEpoch}',
        senderId: senderId,
        senderName: senderName,
        text: text,
        timestamp: DateTime.now(),
      );

      final prefs = await SharedPreferences.getInstance();
      final key = _messagesKeyPrefix + callId;
      
      // Get existing messages
      final messagesJson = prefs.getStringList(key) ?? [];
      
      // Add new message
      messagesJson.add(jsonEncode(message.toJson()));
      
      // Save back to preferences
      await prefs.setStringList(key, messagesJson);

      log.d('[Chat] Message sent to call $callId');
    } catch (e) {
      log.e('[Chat] Failed to send message: $e');
      rethrow;
    }
  }

  /// Get all messages for a specific call
  Future<List<ChatMessage>> getCallMessages(String callId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _messagesKeyPrefix + callId;
      final messagesJson = prefs.getStringList(key) ?? [];

      final messages = messagesJson
          .map((json) => ChatMessage.fromJson(jsonDecode(json)))
          .toList();

      log.d('[Chat] Retrieved ${messages.length} messages for call $callId');
      return messages;
    } catch (e) {
      log.e('[Chat] Failed to get messages: $e');
      return [];
    }
  }

  /// Listen to message updates for a specific call (stream simulation)
  Stream<List<ChatMessage>> listenToMessages(String callId) async* {
    try {
      // Emit initial messages
      yield await getCallMessages(callId);
      
      // For real-time updates, would need to implement polling or native listeners
      // For now, just emit once
    } catch (e) {
      log.e('[Chat] Error setting up message listener: $e');
      yield [];
    }
  }

  /// Delete a specific message
  Future<void> deleteMessage({
    required String callId,
    required String messageId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _messagesKeyPrefix + callId;
      
      final messagesJson = prefs.getStringList(key) ?? [];
      
      // Remove message with matching ID
      messagesJson.removeWhere((json) {
        final message = ChatMessage.fromJson(jsonDecode(json));
        return message.id == messageId;
      });
      
      await prefs.setStringList(key, messagesJson);

      log.d('[Chat] Message $messageId deleted from call $callId');
    } catch (e) {
      log.e('[Chat] Failed to delete message: $e');
      rethrow;
    }
  }

  /// Delete all messages for a call (call cleanup)
  Future<void> deleteCallMessages(String callId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _messagesKeyPrefix + callId;
      
      await prefs.remove(key);

      log.i('[Chat] All messages deleted for call $callId');
    } catch (e) {
      log.e('[Chat] Failed to delete call messages: $e');
      rethrow;
    }
  }
}
