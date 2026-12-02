import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/chat/chat_controller.dart';
import '../services/ai/inference_service.dart';
import '../services/database/conversation_store.dart';
import '../services/database/knowledge_base_database.dart';
import '../services/embeddings/embedding_service.dart';

/// Releases everything LocalMind holds before the app quits.
///
/// Quitting skips Riverpod's disposal, so without this an answer being
/// written would be lost and the models would never be closed. Only what was
/// actually opened is touched, and the whole shutdown is capped so quitting
/// never hangs.
Future<void> shutDown(WidgetRef ref) async {
  final watch = Stopwatch()..start();
  try {
    await _release(ref).timeout(const Duration(seconds: 8));
    debugPrint(
      'LocalMind shut down cleanly in ${watch.elapsedMilliseconds} ms',
    );
  } catch (error) {
    debugPrint('LocalMind shutdown incomplete: $error');
  }
}

Future<void> _release(WidgetRef ref) async {
  if (ref.read(chatControllerProvider.exists)) {
    await ref.read(chatControllerProvider.notifier).prepareForExit();
  }
  if (ref.read(inferenceServiceProvider.exists)) {
    await ref.read(inferenceServiceProvider).unload();
  }
  if (ref.read(embeddingServiceProvider.exists)) {
    await ref.read(embeddingServiceProvider).unload();
  }
  if (ref.read(knowledgeBaseDatabaseProvider.exists)) {
    await ref.read(knowledgeBaseDatabaseProvider).value?.close();
  }
  if (ref.read(conversationStoreProvider.exists)) {
    await ref.read(conversationStoreProvider).value?.close();
  }
}
