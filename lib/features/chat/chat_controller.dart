import 'package:flutter_edge_ai/flutter_edge_ai.dart'
    show ContextLimitException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/error_messages.dart';
import '../../services/ai/inference_service.dart';
import '../knowledge_base/knowledge_retriever.dart';
import '../knowledge_base/rag_prompt.dart';
import '../model_management/model_controller.dart';

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.isUser,
    this.isError = false,
    this.retrieval,
    this.historyWasReset = false,
  });

  final String text;
  final bool isUser;
  final bool isError;

  /// For replies: what the knowledge base contributed. Null while searching.
  final Retrieval? retrieval;

  /// For replies: the conversation was too long and earlier turns were
  /// dropped from the model's memory before answering.
  final bool historyWasReset;

  ChatMessage copyWith({
    String? text,
    bool? isError,
    Retrieval? retrieval,
    bool? historyWasReset,
  }) => ChatMessage(
    text: text ?? this.text,
    isUser: isUser,
    isError: isError ?? this.isError,
    retrieval: retrieval ?? this.retrieval,
    historyWasReset: historyWasReset ?? this.historyWasReset,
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

/// Answers questions with retrieval-augmented generation:
/// search the knowledge base, add the passages to the prompt, stream Gemma's
/// reply.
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
    final question = text.trim();
    if (question.isEmpty || state.isGenerating) return;

    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(text: question, isUser: true),
        const ChatMessage(text: '', isUser: false),
      ],
      isGenerating: true,
    );

    try {
      final retrieval = await _retrieve(question);
      if (!ref.mounted) return;
      _updateReply((reply) => reply.copyWith(retrieval: retrieval));

      final prompt = buildRagPrompt(question, retrieval);
      try {
        await _streamReply(prompt);
      } on ContextLimitException {
        // The excerpts of earlier turns filled the context window. Start a
        // fresh conversation in the model and answer this question there.
        await _closeSession();
        if (!ref.mounted) return;
        _updateReply(
          (reply) => reply.copyWith(text: '', historyWasReset: true),
        );
        await _streamReply(prompt);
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

  Future<Retrieval> _retrieve(String question) async {
    try {
      final retriever = await ref.read(knowledgeRetrieverProvider.future);
      return await retriever.retrieve(question);
    } catch (_) {
      return const Retrieval(RetrievalOutcome.unavailable);
    }
  }

  Future<void> _streamReply(String prompt) async {
    final session = _session ??= await ref
        .read(inferenceServiceProvider)
        .openChat(systemInstruction: ragSystemInstruction);
    await for (final token in session.send(prompt)) {
      if (!ref.mounted) return;
      _updateReply((reply) => reply.copyWith(text: reply.text + token));
    }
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
