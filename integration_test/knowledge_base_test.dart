import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:localmind/core/constants/ai_config.dart';
import 'package:localmind/services/database/entities.dart';
import 'package:localmind/services/database/knowledge_base_database.dart';

/// Checks that SQLite and the bundled sqlite-vec extension work inside the
/// packaged, sandboxed app with the real 768-dimensional profile.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('vector search works in the app bundle', (tester) async {
    final directory = await Directory.systemTemp.createTemp('kb');
    final database = await KnowledgeBaseDatabase.open(
      directory: directory.path,
      profile: AiConfig.embeddingProfile,
    );
    List<double> axis(int i) => List.generate(768, (j) => j == i ? 1.0 : 0.0);

    final document = await database.insertDocument(
      title: 'Sample',
      contentHash: 'sample',
      sizeBytes: 10,
    );
    await database.saveChunks(document.id, [
      EmbeddedChunk(text: 'first', embedding: axis(0)),
      EmbeddedChunk(text: 'second', embedding: axis(1)),
    ]);

    final hits = await database.search(axis(1), topK: 1);
    expect(hits.single.chunk.text, 'second');

    await database.deleteDocument(document.id);
    expect(await database.vectorCount(), 0);

    await database.close();
    await directory.delete(recursive: true);
  });
}
