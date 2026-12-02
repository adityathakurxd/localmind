import 'dart:ffi' show Abi;

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:flutter_edge_ai_rag/flutter_edge_ai_rag.dart';

abstract final class AiConfig {
  /// Gemma 4 E2B instruction-tuned, the generic `.litertlm` build that runs on
  /// CPU and GPU on every desktop platform. The catalog pins the download to a
  /// Hugging Face commit and verifies its SHA-256.
  static final LiteRtLmVariant chatModel = LiteRtLmModels.gemma4E2bIt.generic;

  static String get chatModelName => LiteRtLmModels.gemma4E2bIt.displayName;

  /// EmbeddingGemma 2 Text 270M: 768-dimensional text embeddings, 165 MB,
  /// tokenizer included. Separate from the chat model.
  static final LiteRtEmbedderVariant embeddingModel =
      LiteRtEmbedders.embeddinggemma2Text270m.generic;

  static String get embeddingModelName =>
      LiteRtEmbedders.embeddinggemma2Text270m.displayName;

  /// Everything the onboarding downloads.
  static int get totalDownloadBytes =>
      chatModel.file.sizeBytes + embeddingModel.model.sizeBytes;

  /// Identifies the vector space stored in the knowledge base. The store
  /// refuses to mix vectors from a different embedding model.
  static final embeddingProfile = EmbeddingProfile(
    id: embeddingModel.ragProfileId,
    dimension: embeddingModel.dimension,
  );

  /// The context window: system prompt, history, excerpts and reply together.
  ///
  /// Measured on an M1 Pro with Gemma 4 E2B on the GPU: 4,096 tokens keep the
  /// app at about 0.8 GB; 8,192 tokens reach about 1.6 GB once full, and
  /// 16,384 about 2.5 GB. Machines with plenty of memory get the larger
  /// window, which fits roughly twice as many questions per conversation.
  static const defaultContextWindowTokens = 4096;
  static const largeContextWindowTokens = 8192;
  static const largeContextMinMemoryBytes = 16 * _gibibyte;

  static int contextWindowFor(int? totalMemoryBytes) =>
      totalMemoryBytes != null && totalMemoryBytes >= largeContextMinMemoryBytes
      ? largeContextWindowTokens
      : defaultContextWindowTokens;

  /// The last positions of the window never take a new message: LiteRT-LM
  /// needs room for its smallest prefill step (128 tokens for Gemma 4).
  static const reservedPrefillTokens = 128;

  /// Upper bound for a single reply.
  static const maxOutputTokens = 1024;

  /// Messages replayed into the model when a saved conversation is reopened.
  /// Only questions and answers are replayed, not the retrieved excerpts.
  static const replayedMessages = 6;

  /// Load the chat model when the app starts, if it is installed, so the
  /// first question does not wait for it.
  static const loadChatModelOnStartup = true;

  static const preferredBackend = PreferredBackend.gpu;

  /// CPU architectures LiteRT-LM ships native libraries for on desktop.
  static const supportedAbis = {
    Abi.macosArm64,
    Abi.windowsX64,
    Abi.linuxX64,
    Abi.linuxArm64,
  };

  /// Below this, Gemma 4 E2B usually still runs but competes with other apps
  /// for memory. Used to warn, never to block.
  static const recommendedMemoryBytes = 8 * _gibibyte;

  /// Below this, loading the model is likely to fail or be very slow.
  static const lowMemoryBytes = 6 * _gibibyte;

  /// Free space to keep beyond the model file itself.
  static const diskHeadroomBytes = 1 * _gibibyte;

  /// Speed test: a short generation right after setup and on demand.
  static const speedTestPrompt =
      'Explain in two short paragraphs why the sky is blue.';
  static const speedTestMaxTokens = 64;

  /// Generation speed ratings. Below [usableTokensPerSecond] answers take
  /// minutes; LocalMind warns but lets the user continue.
  static const fastTokensPerSecond = 15.0;
  static const usableTokensPerSecond = 5.0;

  /// Share of the context window after which the chat suggests a new chat.
  static const contextWarningFraction = 0.8;

  static const _gibibyte = 1024 * 1024 * 1024;

  static const systemInstruction =
      'You are LocalMind, a helpful assistant that runs entirely on the '
      "user's computer. Answer clearly and concisely.";
}
