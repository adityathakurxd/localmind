import 'dart:async';

import 'package:flutter_edge_ai/flutter_edge_ai.dart'
    show ContextLimitException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ai_config.dart';
import '../../core/errors/error_messages.dart';
import '../../services/ai/inference_service.dart';
import '../../services/ai/speed_test.dart';
import '../../services/device/process_usage.dart';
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
    this.contextTokens = 0,
    this.lastAnswer,
  });

  final List<ChatMessage> messages;
  final bool isGenerating;

  /// The saved conversation shown, or null for a new, unsaved one.
  final int? conversationId;

  /// Tokens the model's current conversation holds: instructions, replayed
  /// history, questions with their excerpts, and answers.
  final int contextTokens;

  /// Speed and CPU usage of the most recent answer.
  final AnswerStats? lastAnswer;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isGenerating,
    int? conversationId,
    int? contextTokens,
    AnswerStats? lastAnswer,
  }) => ChatState(
    messages: messages ?? this.messages,
    isGenerating: isGenerating ?? this.isGenerating,
    conversationId: conversationId ?? this.conversationId,
    contextTokens: contextTokens ?? this.contextTokens,
    lastAnswer: lastAnswer ?? this.lastAnswer,
  );
}

/// A message too long to fit the context window even in a new conversation.
class MessageTooLongException implements Exception {
  const MessageTooLongException({required this.tokens, required this.limit});

  final int tokens;
  final int limit;
}

/// Answers questions with retrieval-augmented generation:
/// search the knowledge base, add the passages to the prompt, stream Gemma's
/// reply, then save the exchange.
class ChatController extends Notifier<ChatState> {
  ChatSession? _session;
  int _instructionTokens = 0;
  Future<void>? _inFlight;

  int get contextLimit => ref.read(contextWindowProvider);

  /// Room for new input: LiteRT-LM keeps the last positions of the window
  /// for its prefill steps.
  int get _usableTokens => contextLimit - AiConfig.reservedPrefillTokens;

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

    final done = Completer<void>();
    _inFlight = done.future;
    try {
      final retrieval = await _retrieve(question);
      if (!ref.mounted) return;
      _updateReply((reply) => reply.copyWith(retrieval: retrieval));

      final prompt = buildRagPrompt(question, retrieval);
      var session = await _sessionFor(history);
      final promptTokens = await session.countTokens(prompt);
      if (_instructionTokens + promptTokens > _usableTokens) {
        throw MessageTooLongException(
          tokens: promptTokens,
          limit: _usableTokens - _instructionTokens,
        );
      }
      if (state.contextTokens + promptTokens > _usableTokens) {
        // Earlier turns fill the window: answer in a fresh conversation
        // rather than waiting for the engine to refuse the message.
        session = await _restartSession();
      }
      try {
        await _streamReply(session, prompt, promptTokens);
      } on ContextLimitException {
        session = await _restartSession();
        await _streamReply(session, prompt, promptTokens);
      }
    } catch (error) {
      if (!ref.mounted) return;
      _updateReply(
        (reply) => reply.copyWith(text: _describe(error), isError: true),
      );
    } finally {
      if (ref.mounted) {
        state = state.copyWith(isGenerating: false);
        await _saveLastExchange(question);
      }
      done.complete();
      _inFlight = null;
    }
  }

  Future<void> stop() async => _session?.stop();

  /// Stops an answer in progress, waits for it to be saved and closes the
  /// model's conversation. Called before the app quits.
  Future<void> prepareForExit() async {
    if (state.isGenerating) await stop();
    await _inFlight?.timeout(const Duration(seconds: 5), onTimeout: () {});
    await _closeSession();
  }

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

  /// The open conversation, or a new one told the recent [history].
  Future<ChatSession> _sessionFor(List<ChatMessage> history) async {
    if (_session case final session?) return session;
    final turns = [
      for (final message
          in history
              .where((m) => !m.isError)
              .toList()
              .reversed
              .take(AiConfig.replayedMessages)
              .toList()
              .reversed)
        (text: message.text, isUser: message.isUser),
    ];
    final session = _session = await ref
        .read(inferenceServiceProvider)
        .openChat(systemInstruction: ragSystemInstruction, history: turns);
    _instructionTokens = await session.countTokens(ragSystemInstruction);
    var used = _instructionTokens;
    for (final turn in turns) {
      used += await session.countTokens(turn.text);
    }
    if (ref.mounted) state = state.copyWith(contextTokens: used);
    return session;
  }

  Future<ChatSession> _restartSession() async {
    await _closeSession();
    _updateReply((reply) => reply.copyWith(text: '', historyWasReset: true));
    return _sessionFor(const []);
  }

  Future<void> _streamReply(
    ChatSession session,
    String prompt,
    int promptTokens,
  ) async {
    final cpuStart = processCpuTime();
    final watch = Stopwatch()..start();
    Duration? firstToken;
    await for (final token in session.send(prompt)) {
      if (!ref.mounted) return;
      firstToken ??= watch.elapsed;
      _updateReply((reply) => reply.copyWith(text: reply.text + token));
    }
    watch.stop();
    if (!ref.mounted) return;
    final answerTokens = await session.countTokens(state.messages.last.text);
    if (!ref.mounted) return;
    state = state.copyWith(
      contextTokens: state.contextTokens + promptTokens + answerTokens,
      lastAnswer: AnswerStats(
        tokens: answerTokens,
        duration: watch.elapsed - (firstToken ?? Duration.zero),
        cpuPercent: cpuPercentSince(cpuStart, watch.elapsed),
      ),
    );
  }

  String _describe(Object error) => error is MessageTooLongException
      ? 'Your message is about ${error.tokens} tokens, but LocalMind can '
            'read about ${error.limit} tokens at once on this computer. '
            'Shorten it or split it into parts.'
      : describeError(error);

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
    if (ref.mounted && state.contextTokens != 0) {
      state = ChatState(
        messages: state.messages,
        isGenerating: state.isGenerating,
        conversationId: state.conversationId,
        lastAnswer: state.lastAnswer,
      );
    }
    await session?.close();
  }
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);
