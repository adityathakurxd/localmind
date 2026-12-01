import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

abstract final class AiConfig {
  /// Gemma 4 E2B instruction-tuned, the generic `.litertlm` build that runs on
  /// CPU and GPU on every desktop platform. The catalog pins the download to a
  /// Hugging Face commit and verifies its SHA-256.
  static final LiteRtLmVariant chatModel = LiteRtLmModels.gemma4E2bIt.generic;

  static String get chatModelName => LiteRtLmModels.gemma4E2bIt.displayName;
  static String get chatModelFileName => chatModel.file.installFilename;
  static int get chatModelSizeBytes => chatModel.file.sizeBytes;

  /// The whole context window: system prompt, history and reply together.
  static const contextWindowTokens = 4096;

  /// Upper bound for a single reply.
  static const maxOutputTokens = 1024;

  static const preferredBackend = PreferredBackend.gpu;

  static const systemInstruction =
      'You are LocalMind, a helpful assistant that runs entirely on the '
      "user's computer. Answer clearly and concisely.";
}
