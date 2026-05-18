import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/videochat_models.dart';
import '../services/chat_service.dart';
import 'videochat_provider.dart';
import '../services/logger_service.dart';

/// Provider for ChatService instance
final chatServiceProvider = Provider<ChatService>((ref) {
  log.d('[Provider] Creating ChatService instance');
  return ChatService();
});

/// Provider for streaming messages in real-time from Firestore
final messagesStreamProvider = StreamProvider<List<ChatMessage>>((ref) async* {
  final callId = ref.watch(currentCallIdProvider);
  
  if (callId == null) {
    log.w('[ChatProvider] No callId available, streaming empty list');
    yield [];
    return;
  }

  final chatService = ref.watch(chatServiceProvider);
  log.d('[ChatProvider] Starting to listen to messages for call: $callId');
  
  yield* chatService.listenToMessages(callId);
});

/// State notifier for sending messages
class SendMessageNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    // No initial state needed
  }

  Future<void> sendMessage(String text) async {
    final callId = ref.read(currentCallIdProvider);
    final userId = ref.read(currentUserIdProvider);
    final userName = ref.read(currentUserNameProvider) ?? 'User';

    if (callId == null || userId == null) {
      log.e('[SendMessage] Missing callId or userId');
      state = AsyncValue.error(
        Exception('Call ID or User ID not set'),
        StackTrace.current,
      );
      return;
    }

    state = const AsyncValue.loading();

    try {
      final chatService = ref.read(chatServiceProvider);
      await chatService.sendMessage(
        callId: callId,
        senderId: userId,
        senderName: userName,
        text: text,
      );

      state = const AsyncValue.data(null);
      log.d('[SendMessage] Message sent successfully');
    } catch (e, st) {
      log.e('[SendMessage] Failed to send message: $e');
      state = AsyncValue.error(e, st);
    }
  }
}

/// Provider for sending messages
final sendMessageProvider = AsyncNotifierProvider<SendMessageNotifier, void>(
  () => SendMessageNotifier(),
);
