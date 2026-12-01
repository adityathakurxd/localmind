import 'dart:math';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_rag/flutter_edge_ai_rag.dart';
import 'package:localmind/services/embeddings/embedding_service.dart';

import 'fake_inference_service.dart';

/// Deterministic stand-in for EmbeddingGemma.
///
/// Each word adds 1 to one of [dimension] buckets (chosen by a stable hash),
/// and the vector is normalised. Texts that share words point in similar
/// directions, which is enough to test ranking end to end.
class FakeEmbeddingService with FakeModelLifecycle implements EmbeddingService {
  FakeEmbeddingService({bool installed = true}) {
    this.installed = installed;
  }

  static const dimension = 16;
  static final profile = EmbeddingProfile(
    id: 'fake-bag-of-words-v1',
    dimension: dimension,
  );

  /// When set, embedding any passage containing this text throws.
  String? failOn;
  bool failQueries = false;
  int embedCalls = 0;
  final queries = <String>[];

  @override
  String get displayName => 'Fake embedding model';

  @override
  String get fileName => 'fake-embedder.litertlm';

  @override
  int get maxInputTokens => 1024;

  @override
  Future<List<List<double>>> embedDocuments(
    List<String> passages, {
    CancelToken? cancelToken,
  }) async {
    embedCalls++;
    for (final passage in passages) {
      if (failOn != null && passage.contains(failOn!)) {
        throw StateError('Embedding failed');
      }
    }
    return [for (final passage in passages) vectorFor(passage)];
  }

  @override
  Future<List<double>> embedQuery(String query) async {
    queries.add(query);
    if (failQueries) throw StateError('No active embedding model');
    return vectorFor(query);
  }

  static List<double> vectorFor(String text) {
    final vector = List<double>.filled(dimension, 0);
    for (final word in text.toLowerCase().split(RegExp(r'[^a-z0-9]+'))) {
      if (word.length < 3) continue;
      final bucket = word.codeUnits.fold(7, (h, c) => (h * 31 + c) % 1000003);
      vector[bucket % dimension] += 1;
    }
    final norm = sqrt(vector.fold(0.0, (sum, v) => sum + v * v));
    if (norm == 0) {
      vector[0] = 1;
      return vector;
    }
    return [for (final v in vector) v / norm];
  }
}
