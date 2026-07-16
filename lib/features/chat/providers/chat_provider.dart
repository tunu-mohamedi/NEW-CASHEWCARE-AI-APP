import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../backend/activity_log_service.dart';
import '../models/chat_message.dart';
import '../services/gemini_service.dart';

final chatProvider =
    StateNotifierProvider<ChatNotifier, List<ChatMessage>>((ref) {
  return ChatNotifier();
});

class ChatNotifier extends StateNotifier<List<ChatMessage>> {
  ChatNotifier() : super([]) {
    GeminiService.instance.initialize();
  }

  final _uuid = const Uuid();

  bool get isSending => state.isNotEmpty && state.last.isStreaming;

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty || isSending) return;

    final userMsg = ChatMessage(
      id: _uuid.v4(),
      text: text.trim(),
      isUser: true,
      createdAt: DateTime.now(),
    );
    state = [...state, userMsg];

    ActivityLogService.instance.logChatQuery(query: text.trim());

    final aiMsg = ChatMessage(
      id: _uuid.v4(),
      text: '',
      isUser: false,
      createdAt: DateTime.now(),
      isStreaming: true,
    );
    state = [...state, aiMsg];

    try {
      final stream = GeminiService.instance.sendMessage(text.trim());
      await for (final chunk in stream) {
        state = [
          for (final m in state)
            if (m.id == aiMsg.id)
              m.copyWith(text: m.text + chunk)
            else
              m,
        ];
      }
    } catch (e) {
      state = [
        for (final m in state)
          if (m.id == aiMsg.id)
            m.copyWith(text: 'Error: ${e.toString()}')
          else
            m,
      ];
    } finally {
      state = [
        for (final m in state)
          if (m.id == aiMsg.id) m.copyWith(isStreaming: false) else m,
      ];
    }
  }

  void clearChat() {
    state = [];
    GeminiService.instance.resetChat();
  }
}
