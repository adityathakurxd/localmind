import 'package:flutter_edge_ai/flutter_edge_ai.dart'
    show ContextLimitException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ai_config.dart';
import '../../core/errors/error_messages.dart';
import '../../services/ai/inference_service.dart';
import '../../services/database/conversation_store.dart';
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

  StoredMessage toStored() => StoredMessage(
    isUser: isUser,
    text: text,
    isError: isError,
    retrievalOutcome: retrieval?.outcome.name,
    sources: retrieval?.hits ?? const [],
    historyWasReset: historyWasReset,
  );

  static ChatMessage fromStored(StoredMessage stored) => ChatMessage(
    text: stored.text,
    isUser: stored.isUser,
    isError: stored.isError,
    retrieval: switch (stored.retrievalOutcome) {
      final String name => Retrieval(
        RetrievalOutcome.values.byName(name),
        stored.sources,
      ),
      null => null,
    },
    historyWasReset: stored.historyWasReset,
  );
}

class ChatState {
  const ChatState({
    this.messages = const [],
    this.isGenerating = false,
    this.conversationId,
  });

  final List<ChatMessage> messages;
  final bool isGenerating;

  /// The saved conversation shown, or null for a new, unsaved one.
  final int? conversationId;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isGenerating,
    int? conversationId,
  }) => ChatState(
    messages: messages ?? this.messages,
    isGenerating: isGenerating ?? this.isGenerating,
    conversationId: conversationId ?? this.conversationId,
  );
}

/// Answers questions with retrieval-augmented generation:
/// search the knowledge base, add the passages to the prompt, stream Gemma's
/// reply, then save the exchange.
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

    // Earlier turns, for when the model has to be told the conversation again.
    final history = state.messages;
    state = state.copyWith(
      messages: [
        ...history,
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
        await _streamReply(prompt, history);
      } on ContextLimitException {
        // The excerpts of earlier turns filled the context window. Start a
        // fresh conversation in the model and answer this question there.
        await _closeSession();
        if (!ref.mounted) return;
        _updateReply(
          (reply) => reply.copyWith(text: '', historyWasReset: true),
        );
        await _streamReply(prompt, const []);
      }
    } catch (error) {
      if (!ref.mounted) return;
      _updateReply(
        (reply) => reply.copyWith(text: describeError(error), isError: true),
      );
    } finally {
      if (ref.mounted) {
        state = state.copyWith(isGenerating: false);
        await _saveLastExchange(question);
      }
    }
  }

  Future<void> stop() async => _session?.stop();

  Future<void> newChat() async {
    if (state.isGenerating) await stop();
    await _closeSession();
    state = const ChatState();
  }

  /// Shows a saved conversation. The model is told its recent turns when the
  /// next question is asked.
  Future<void> openConversation(int conversationId) async {
    if (state.isGenerating) await stop();
    await _closeSession();
    final store = await ref.read(conversationStoreProvider.future);
    final messages = await store.getMessages(conversationId);
    if (!ref.mounted) return;
    state = ChatState(
      conversationId: conversationId,
      messages: messages.map(ChatMessage.fromStored).toList(),
    );
  }

  Future<void> deleteConversation(int conversationId) async {
    final store = await ref.read(conversationStoreProvider.future);
    await store.deleteConversation(conversationId);
    if (!ref.mounted) return;
    if (state.conversationId == conversationId) await newChat();
    ref.invalidate(conversationListProvider);
  }

  Future<Retrieval> _retrieve(String question) async {
    try {
      final retriever = await ref.read(knowledgeRetrieverProvider.future);
      return await retriever.retrieve(question);
    } catch (_) {
      return const Retrieval(RetrievalOutcome.unavailable);
    }
  }

  Future<void> _streamReply(String prompt, List<ChatMessage> history) async {
    final session = _session ??= await ref
        .read(inferenceServiceProvider)
        .openChat(
          systemInstruction: ragSystemInstruction,
          history: [
            for (final message
                in history
                    .where((m) => !m.isError)
                    .toList()
                    .reversed
                    .take(AiConfig.replayedMessages)
                    .toList()
                    .reversed)
              (text: message.text, isUser: message.isUser),
          ],
        );
    await for (final token in session.send(prompt)) {
      if (!ref.mounted) return;
      _updateReply((reply) => reply.copyWith(text: reply.text + token));
    }
  }

  /// Saves the question and its reply. Saving is best effort: a failure
  /// never interrupts the conversation.
  Future<void> _saveLastExchange(String question) async {
    try {
      final store = await ref.read(conversationStoreProvider.future);
      final conversationId =
          state.conversationId ??
          await store.createConversation(_titleFor(question));
      final messages = state.messages;
      await store.addMessages(conversationId, [
        messages[messages.length - 2].toStored(),
        messages.last.toStored(),
      ]);
      if (!ref.mounted) return;
      state = state.copyWith(conversationId: conversationId);
      ref.invalidate(conversationListProvider);
    } catch (_) {
      // The conversation stays on screen; only its history is not kept.
    }
  }

  static String _titleFor(String question) {
    final singleLine = question.replaceAll(RegExp(r'\s+'), ' ');
    return singleLine.length <= 60
        ? singleLine
        : '${singleLine.substring(0, 57)}…';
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
