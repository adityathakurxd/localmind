import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/error_messages.dart';
import '../../services/ai/inference_service.dart';
import '../model_management/model_controller.dart';

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.isUser,
    this.isError = false,
  });

  final String text;
  final bool isUser;
  final bool isError;

  ChatMessage copyWith({String? text, bool? isError}) => ChatMessage(
    text: text ?? this.text,
    isUser: isUser,
    isError: isError ?? this.isError,
  );
}

class ChatState {
  const ChatState({this.messages = const [], this.isGenerating = false});

  final List<ChatMessage> messages;
  final bool isGenerating;

  ChatState copyWith({List<ChatMessage>? messages, bool? isGenerating}) =>
      ChatState(
        messages: messages ?? this.messages,
        isGenerating: isGenerating ?? this.isGenerating,
      );
}

class ChatController extends Notifier<ChatState> {
  ChatSession? _session;

  @override
  ChatState build() {
    ref.onDispose(_closeSession);
    ref.listen(
      modelControllerProvider(ModelKind.chat).select((model) => model.status),
      (_, status) {
        if (status != ModelStatus.ready) _closeSession();
      },
    );
    return const ChatState();
  }

  Future<void> send(String text) async {
    final prompt = text.trim();
    if (prompt.isEmpty || state.isGenerating) return;

    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(text: prompt, isUser: true),
        const ChatMessage(text: '', isUser: false),
      ],
      isGenerating: true,
    );

    try {
      final session = _session ??= await ref
          .read(inferenceServiceProvider)
          .openChat();
      await for (final token in session.send(prompt)) {
        if (!ref.mounted) return;
        _updateReply((reply) => reply.copyWith(text: reply.text + token));
      }
    } catch (error) {
      if (!ref.mounted) return;
      _updateReply(
        (reply) => reply.copyWith(text: describeError(error), isError: true),
      );
    } finally {
      if (ref.mounted) state = state.copyWith(isGenerating: false);
    }
  }

  Future<void> stop() async => _session?.stop();

  Future<void> newChat() async {
    if (state.isGenerating) await stop();
    await _closeSession();
    state = const ChatState();
  }

  void _updateReply(ChatMessage Function(ChatMessage reply) update) {
    final messages = [...state.messages];
    messages[messages.length - 1] = update(messages.last);
    state = state.copyWith(messages: messages);
  }

  Future<void> _closeSession() async {
    final session = _session;
    _session = null;
    await session?.close();
  }
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);
