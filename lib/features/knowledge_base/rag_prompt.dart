import 'knowledge_retriever.dart';
import 'numeric_facts.dart';

/// System instruction for every chat.
///
/// LocalMind is a general assistant first. Excerpts from the user's documents
/// are attached only when they are relevant, and only then is the answer
/// restricted to them. Without excerpts the model must answer normally and
/// not mention documents at all: small models otherwise fixate on the missing
/// documents and refuse ("I have not received any documents").
const ragSystemInstruction = '''
You are LocalMind, a helpful, knowledgeable assistant that runs entirely on
the user's computer. Answer any question or request as well as you can: give
complete, practical answers, follow the requested format and length, and use
Markdown (headings, lists, bold) when it helps. Write calculations as plain
text, for example "(178,000 − 132,000) ÷ 132,000 × 100 = 34.85%". Never use
LaTeX.

Some messages start with numbered excerpts from the user's own documents.
Only for those messages:
- Answer from the excerpts and cite the ones you used, for example [1] or
  [2][3].
- Keep different metrics apart: subscribers, views, impressions, revenue and
  so on are different numbers, even when they appear in the same row.
- Do not confuse a monthly figure with a running total, and keep events in
  the order the excerpts give them.
- When the question asks for a calculation, give the result, not just the
  source figures.
- If "Verified calculations" are provided, they are exact. Copy their
  numbers into your answer and do not calculate those values yourself or
  give any other figure for them.
- State only what the excerpts support. Do not claim that something happened
  or was decided unless an excerpt says so. If the excerpts are not enough,
  say what is missing, then help from general knowledge if you can.
- Never invent values.
- Keep the answer concise: the direct answer first, then the supporting
  figures, the calculation if there is one, and the citations.''';

/// The message sent to the model for [question].
///
/// With relevant passages, they are numbered so the answer can cite them,
/// followed by exact results for any calculation the question asks for.
/// Without, the question is sent as is: the interface already tells the user
/// that the answer comes from general knowledge.
String buildRagPrompt(String question, Retrieval retrieval) {
  if (retrieval.outcome != RetrievalOutcome.grounded) return question;

  final prompt = StringBuffer('Excerpts from my documents:\n\n');
  for (final (index, hit) in retrieval.hits.indexed) {
    prompt
      ..writeln('[${index + 1}] From "${hit.documentTitle}":')
      ..writeln(hit.chunk.text)
      ..writeln();
  }

  final calculations = verifiedCalculations(question, [
    for (final hit in retrieval.hits) hit.chunk.text,
  ]);
  if (calculations.isNotEmpty) {
    prompt.writeln(
      'Verified calculations (exact, computed by LocalMind from the '
      'excerpts; copy these numbers, do not recalculate them):',
    );
    for (final calculation in calculations) {
      prompt.writeln('- $calculation');
    }
    prompt.writeln();
  }

  prompt.write(
    'Answer using these excerpts and cite the excerpt numbers.\n\n'
    'Question: $question',
  );
  return prompt.toString();
}
