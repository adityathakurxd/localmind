# LocalMind workshop prompts

Build LocalMind, a private, offline knowledge assistant for desktop, with an AI
coding assistant, one milestone at a time.

These prompts were written after building the app end to end. Each one carries
what we learned: package versions that work together, the exact APIs, and the
pitfalls that cost time. They tell the assistant *what* to build and *what to
watch out for*, but still ask it to read the package docs and verify, because
versions move on.

## How to use them

1. Start an empty folder and open your AI coding assistant there.
2. Paste the **Project brief** first. If your assistant supports a project
   instructions file (for example `CLAUDE.md` or `AGENTS.md`), save the brief
   there instead so it applies to every prompt.
3. Paste one milestone prompt at a time. Let the assistant finish, check the
   result yourself (each prompt ends with a checklist), then move on.
4. Stuck or short on time? Check out the matching tag from the reference repo
   and continue from there:

   ```sh
   git clone https://github.com/adityathakurxd/localmind.git
   git checkout 04-local-vector-db   # any milestone tag
   ```

| Prompt | Tag in the reference repo | You end up with |
| --- | --- | --- |
| 0. Project brief | — | Shared rules for every milestone |
| 1. Flutter setup | `01-flutter-setup` | Desktop shell with sidebar and routing |
| 2. Local AI | `02-local-ai-integration` | Gemma 4 E2B chatting on your machine |
| 3. Onboarding | `03-onboarding-model-management` | Device check and guided model download |
| 4. Vector database | `04-local-vector-db` | SQLite + sqlite-vec knowledge base |
| 5. Embeddings | `05-embeddings` | Documents indexed with EmbeddingGemma |
| 6. RAG | `06-rag` | Answers from your documents, with sources |
| 7. Final app | `07-final-app` | Import, saved chats, settings |
| 8. Brand design | `08-brand-design` | Logo, palette, font, app icons |
| 9. Performance | `09-performance` | Clean shutdown, context limits, speed and CPU |
| 10. Sidebar | `10-sidebar-design` | Collapsible sidebar with a gradient header |

**Before you start:** Flutter 3.50.1 or newer, a desktop toolchain (Xcode +
CocoaPods on macOS, Visual Studio 2022 on Windows, GTK dev packages on Linux),
about 3 GB of free disk space and 8 GB of RAM. Apple Silicon Mac, Windows
x64 or Linux x64/arm64 (the inference engine has no Intel Mac or Windows ARM
build).

---

## 0. Project brief

Paste this first, or save it as your assistant's project instructions file.

````text
We are building LocalMind: a private, offline-first AI knowledge assistant for
desktop, in Flutter and Dart. Users import their notes and documents; the app
embeds them locally, stores them in a local vector database, and answers
questions with an on-device Gemma model. Nothing leaves the computer.

We build it in milestones. Only work on the milestone I ask for. When it is
done, stop and wait for me.

Stack (these versions are known to work together; check pub.dev for newer
compatible versions, but do not mix major versions of the flutter_edge_ai
packages):
- Flutter 3.50.1+ (Dart 3.14), desktop only: macOS, Windows, Linux
- State management and dependency injection: flutter_riverpod 3.x, providers
  written by hand (no code generation)
- Routing: go_router 18.x
- On-device AI: flutter_edge_ai 2.8.x + flutter_edge_ai_litertlm 1.22.x
  (LiteRT-LM engine)
- Chat model: Gemma 4 E2B instruction-tuned; embeddings: EmbeddingGemma 2 Text
  270M (added in a later milestone)
- Storage: sqlite3 3.x, flutter_edge_ai_sqlite 2.3.x (sqlite-vec) and
  flutter_edge_ai_rag 1.3.x (added in a later milestone)

Important facts about this stack:
- Flutter moved Material into the `material_ui` package and go_router 18
  depends on it. Import `package:material_ui/material_ui.dart` everywhere,
  never `package:flutter/material.dart`, or you get two different Theme types.
- Read the package README and source in ~/.pub-cache before using an API. Do
  not invent classes, methods or parameters. If something cannot be verified,
  stop and tell me.

Code guidelines:
- Simple, readable Dart. Small widgets. Few comments; explain "why", not "what".
- Layers: lib/app (app, router, theme), lib/core (constants, errors, utils),
  lib/features/<feature> (screens, widgets, Riverpod Notifiers),
  lib/services/<area> (thin wrappers around packages, exposed as providers so
  tests can override them), lib/shared/widgets.
- Every package call that touches AI, the database or the OS goes through a
  service class. Widgets never call packages directly.
- No hardcoded configuration in widgets: put model choices, sizes and
  thresholds in lib/core/constants.
- Handle errors explicitly and show readable messages, not stack traces.
- Do not add a dependency without saying why, and check it supports desktop.

UI direction: a clean desktop productivity tool, not a chatbot. White
background, subtle borders, rounded corners, a sidebar, clear loading, empty,
error and success states, responsive to window size.

Workflow for every milestone:
1. Before coding: give a short plan, the packages involved and the files you
   will touch.
2. After coding: run `dart format`, `flutter analyze` (must be clean) and
   `flutter test`, then build and run the app.
3. Update README.md and docs/ (architecture, roadmap, troubleshooting).
4. Commit with a conventional commit message and create the milestone's git
   tag. Never commit model files, build output, secrets or .env files.
5. Tell me what you built, the results of the checks, and known limitations.
````

---

## 1. Flutter setup

````text
Milestone 1: Flutter project setup. Tag: 01-flutter-setup. No AI yet.

Build:
- A Flutter project for macOS, Windows and Linux only (remove android, ios and
  web folders). App and window title "LocalMind".
- Riverpod: wrap the app in ProviderScope; expose the GoRouter as a Provider
  (routerProvider) so later milestones can add redirects.
- go_router with a StatefulShellRoute.indexedStack: a full-screen /onboarding
  route with a "Get started" button, and shell branches /chat, /documents and
  /settings sharing a sidebar. Each branch keeps its state.
- A sidebar with the app name and the three destinations. Below 900 px window
  width it collapses to icons with tooltips.
- A light theme in lib/app/theme with colour tokens, rounded corners and
  subtle borders. A reusable PageScaffold (title, subtitle, actions, body
  constrained to a readable width) and an EmptyState widget.
- Placeholder screens using EmptyState.
- On macOS, set a minimum window size in MainFlutterWindow.swift.

Pitfalls we hit:
- A ListTile inside a coloured Container asserts ("ListTile background color
  or ink splashes may be invisible"). Use Material(color: …) as the sidebar
  background instead.
- Current Xcode rejects the template's macOS 10.15 deployment target. Set
  MACOSX_DEPLOYMENT_TARGET to 12.0 in the Xcode project (it becomes 14.0 in
  milestone 2).
- Flutter 3.44 cannot build macOS release apps with Xcode 27 (lipo
  -verify_arch fails). Use Flutter 3.50.1 or newer.

Tests: widget tests for onboarding → shell, sidebar navigation, and the
collapsed sidebar at a narrow window size.

Done when: analyze is clean, tests pass, `flutter build macos` (or your
platform) succeeds, and the app opens on onboarding and navigates between the
three sections.
````

---

## 2. Local AI integration

````text
Milestone 2: run Gemma on device and chat with it. Tag: 02-local-ai-integration.
Keep the UI basic; the goal is working local inference.

Read first: the READMEs of flutter_edge_ai and flutter_edge_ai_litertlm in
~/.pub-cache, and lib/src/api/flutter_edge_ai.dart.

Build:
- lib/core/constants/ai_config.dart with the model choice and limits:
  chatModel = LiteRtLmModels.gemma4E2bIt.generic (2.59 GB, ungated, Apache 2.0,
  pinned to a Hugging Face commit with a SHA-256), context window 4096 tokens,
  max reply 1024 tokens, preferred backend GPU, a system instruction.
- lib/services/ai/inference_service.dart, the only class that calls
  FlutterEdgeAi:
  - static initialize(): FlutterEdgeAi.initialize(inferenceEngines:
    const [LiteRtLmEngine()]) — called in main() before runApp.
  - isInstalled(): FlutterEdgeAi.isModelInstalled(file.installFilename)
  - install(onProgress, cancelToken):
    FlutterEdgeAi.installModelFromCatalog(variant).withProgress(…)
    .withCancelToken(…).install()
  - load(): FlutterEdgeAi.getActiveModel(defaults: variant.runtimeDefaults,
    maxTokens: 4096, preferredBackend: gpu, supportImage: false,
    supportAudio: false). The catalog defaults turn image and audio on;
    turn them off to save memory.
  - openChat(): model.openChat(systemInstruction:, maxOutputTokens:), wrapped
    in our own small ChatSession interface (send → Stream<String>, stop,
    close) so the rest of the app never sees engine types and tests can fake
    it. Send with Message.text(text:, isUser: true) — isUser defaults to false
    and then the model answers nothing. Stream TextResponse tokens from
    generateChatResponseAsync().
  - unload() and uninstall() (FlutterEdgeAi.uninstallModel(fileName)).
- A ModelController (Riverpod Notifier) with states checking, notInstalled,
  downloading(progress), installed, loading, ready, error — with cancel and
  retry. Map DownloadException / DownloadError (sealed: network, rateLimited,
  serverError, canceled, …) to readable messages in
  lib/core/errors/error_messages.dart.
- A ChatController that keeps one ChatSession, appends streamed tokens to the
  last message, supports stop and new chat, and closes the session when the
  model is unloaded.
- A Settings screen card to download/cancel/load/unload/remove the model, and
  a basic chat screen (message list + composer, Enter to send).

Platform setup (macOS):
- Deployment target 14.0 in BOTH macos/Podfile (platform :osx, '14.0') and the
  Xcode project.
- Add com.apple.security.network.client to DebugProfile.entitlements and
  Release.entitlements, otherwise the sandboxed download fails.
- The LiteRT-LM native library is downloaded at build time by a build hook;
  the first build needs internet.

Tests:
- Unit tests for ModelController and ChatController with a fake
  InferenceService (override the provider).
- An integration test (integration_test/) that installs the model if allowed
  (--dart-define=ALLOW_MODEL_DOWNLOAD=true), loads it, asks "What is the
  capital of France? Answer in one word." and then "And of Italy?" — the
  second answer proves the session keeps history.

Verify offline: remove only network.client from DebugProfile.entitlements and
run the integration test again. Keep network.server: the test runner talks to
the app through it, and without it the test hangs. Restore the file after.

Done when: the app downloads Gemma, streams answers, and the offline test
passes.
````

---

## 3. Onboarding and model management

````text
Milestone 3: onboarding and model management. Tag: 03-onboarding-model-management.

Build:
- A three-step onboarding: Welcome (what LocalMind is, why offline matters) →
  Check device → Install model → "Open LocalMind".
- lib/services/device/device_info_service.dart returning a DeviceReport:
  - platform and CPU from Abi.current(); supported: macosArm64, windowsX64,
    linuxX64, linuxArm64 (LiteRT-LM has no Intel Mac or Windows ARM build)
  - total RAM: macOS `/usr/sbin/sysctl -n hw.memsize`, Linux /proc/meminfo
    MemTotal, Windows PowerShell
    `(Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory`
  - free disk of getApplicationSupportDirectory(): `df -Pk <dir>` on
    macOS/Linux, `(Get-PSDrive -Name C).Free` on Windows
  - any value that cannot be read is null, never a crash
  Note: flutter_edge_ai_diagnostics measures this process's memory, not the
  machine's RAM, so it does not fit this job.
- A pure function evaluateRequirements(report, modelSizeBytes) returning
  pass/warning/fail checks with human explanations. Low RAM is only ever a
  warning ("Download anyway"); only an unsupported CPU or less free disk than
  the download fails. Put thresholds (8 GB recommended, 6 GB low, 1 GB disk
  headroom) in config.
- Install step: progress in percent and bytes, cancel, readable errors, retry,
  then load the model automatically.
- Persistence with shared_preferences: use SharedPreferencesWithCache, loaded
  in main() and injected by overriding a provider, so reads are synchronous.
  Save onboarding completion and the installed model's file name and date.
- Router redirect: send users to /onboarding until onboarding is complete, and
  away from it afterwards.
- On startup, reconcile the saved status with the engine: if the model files
  are gone, clear the record and tell the user.
- "Set up later" enters the app without a model.

Tests:
- Unit tests for evaluateRequirements (capable device, low RAM warns but never
  blocks, too little disk fails, unsupported CPU fails).
- Widget tests for the onboarding flow with fakes for the device and model
  services; use an in-memory SharedPreferences
  (InMemorySharedPreferencesAsync from shared_preferences_platform_interface).
- An integration test that runs the real DeviceInfoService inside the
  sandboxed macOS app and checks memory and disk are read.

Done when: a fresh install goes through onboarding, a restart skips it, and
the device check shows real numbers.
````

---

## 4. Local vector database

````text
Milestone 4: local vector database. Tag: 04-local-vector-db. No embedding
generation yet; test with deterministic sample vectors.

First, compare desktop SQLite vector options in docs/architecture.md:
flutter_edge_ai_sqlite (sqlite-vec vec0 bundled per platform, KNN inside
SQLite), sqlite_vec (alpha), sqlite3 + cosine in Dart, ObjectBox. We chose
flutter_edge_ai_sqlite with flutter_edge_ai_rag, plus sqlite3 for relational
data.

Build lib/services/database/:
- entities.dart: KnowledgeDocument (id, title, sourcePath, contentHash,
  sizeBytes, status pending|indexing|indexed|failed, chunkCount, errorMessage,
  timestamps), DocumentChunk (id "<documentId>:<index>"), EmbeddedChunk,
  SearchHit (chunk, documentTitle, similarity).
- knowledge_base_database.dart with two files in Application Support:
  - knowledge.db (sqlite3): documents (content_hash UNIQUE) and chunks
    (FOREIGN KEY … ON DELETE CASCADE; run PRAGMA foreign_keys = ON). Version
    the schema with PRAGMA user_version and migrate step by step.
  - vectors.db: FlutterEdgeAiRag(providers: [SqliteVectorStoreProvider()])
    .openVectors(spec: VectorStoreSpec(providerId: 'sqlite', location: …,
    filterSchema: FilterSchema(fields: [FilterField(name: 'document_id',
    type: FilterFieldType.string)])), profile: EmbeddingProfile(id:,
    dimension:)).
  - Operations: insert/get/list/find-by-hash/update-status/delete documents;
    saveChunks (write vectors with addVector(id, embedding, content,
    metadata: '{"document_id": "…"}'), then chunk rows in one transaction;
    on failure remove the vectors again); getChunks; search(queryVector,
    topK, threshold) with searchVector, then read chunks and titles in one
    IN (…) query keeping the KNN order; delete with
    removeWhere(Filter(must: [FieldEquals(key: 'document_id', …)])).
  - The profile binds the vector file to one embedding model; opening it with
    another profile fails. Use the embedding model's profile id and dimension
    (768) from config.
- Point the Documents screen at the database so it opens on startup.

Testing tip that saves an hour: host tests cannot find the vec0 library by
default. `flutter test` builds it into build/native_assets/<os>/ (libvec0.dylib
on macOS, libvec0.so on Linux, vec0.dll on Windows). Set
SqliteVectorStore.debugOverrideDylibPath to that absolute path in setUpAll.

Tests (real SQLite, temp directory, 4-dimensional vectors where each topic is
one axis): insert/retrieve, duplicate hash rejected, status update, chunks
stored with vectors, nearest first with cosine similarity, threshold filters,
delete removes chunks and vectors, saving again replaces, data survives a
reopen, a different profile is refused. Plus an integration test that does
the same inside the packaged app with 768-dimensional vectors.

Done when: all database tests pass on the host and inside the app.
````

---

## 5. Embeddings

````text
Milestone 5: local embeddings and document indexing. Tag: 05-embeddings.

Model choice (document the comparison): EmbeddingGemma 2 Text 270M —
LiteRtEmbedders.embeddinggemma2Text270m.generic: 165 MB, ungated, Apache 2.0,
768 dimensions, 1024-token input, tokenizer inside the .litertlm, runs on the
LiteRT-LM engine we already ship. (EmbeddingGemma 300M v1 is gated and limited
to 256 tokens; Gecko is English-only; ONNX would add another runtime.)

Build:
- Register the backend: FlutterEdgeAi.initialize(inferenceEngines: [...],
  embeddingBackends: const [LiteRtEmbeddingBackend()]).
- lib/services/embeddings/embedding_service.dart, separate from Gemma:
  install with FlutterEdgeAi.installEmbedder().fromCatalog(variant)
  .withProgress(…); installed = activeEmbedderSpec != null &&
  isModelInstalled(fileName); load with getActiveEmbedder(defaults:
  variant.runtimeDefaults); embedDocuments uses embedAll(…, taskType:
  TaskType.retrievalDocument); embedQuery uses embed(…, taskType:
  TaskType.retrievalQuery); uninstall with uninstallEmbedder().
- A LocalModelService interface implemented by both services, and turn
  ModelController into a Riverpod family keyed by ModelKind {chat, embedding}.
  Onboarding installs both models; Settings shows a card for each.
- lib/features/knowledge_base/document_normalizer.dart: rewrite Markdown
  tables as one line per row that repeats the table caption (nearest heading
  above) and the column names, e.g. "Historical growth, March 2026:
  Subscribers 12,200; Monthly Views 96,000." Without this, a table becomes
  "Month Subscribers Monthly Views … March 2026 12,200 96,000 …" and a small
  model mixes up the columns.
- lib/features/knowledge_base/text_chunker.dart: a pure function. Keep every
  line a line (do not merge lines). A Markdown heading starts a new chunk and
  is repeated at the start of every chunk of a long section, so passages
  never mix sections. Split over-long lines at sentences, then words; pack up
  to 800 characters; overlap up to 120 characters. (800 characters stays
  under 1024 tokens even for scripts where one character ≈ one token.)
- document_indexer.dart: trim → SHA-256 → if an indexed copy exists return it
  as a duplicate; if a failed copy exists index it again; else insert as
  pending → indexing → chunk → embed in batches of 8 (report progress) →
  saveChunks → indexed. Any error marks the document failed with a message
  instead of throwing.
- Schema v2 migration: add a content column so failed documents can be
  retried without the original file. List queries must not SELECT * (content
  can be large).
- Documents page: "Add note" dialog, status per document with progress,
  retry, delete with confirmation.

Tests:
- Chunker tests (limits, sentence splits, overlap, nothing lost).
- Indexer tests on the real database with a fake embedder: a deterministic
  bag-of-words vector (hash each word into one of 16 buckets, normalise) is
  enough to test ranking, duplicates, failure and retry.
- An integration test with the real EmbeddingGemma: a question about boiling
  noodles must score higher against a pasta passage than a Flutter passage.

Done when: notes added in the app are indexed and searchable, and the real
model ranks semantically related text higher.
````

---

## 6. Retrieval-augmented generation

````text
Milestone 6: answer questions from the knowledge base. Tag: 06-rag.

First measure, don't guess, the similarity threshold: write a small
integration test that embeds four unrelated passages and asks a matching and
several unrelated questions. With EmbeddingGemma 2 Text 270M we measured
0.79–0.86 for matching pairs and 0.50–0.64 for unrelated ones, so we use
0.68. Put topK (4) and the threshold in config, with the measurement in a
comment.

Build:
- knowledge_retriever.dart: if the knowledge base is empty return
  emptyKnowledgeBase without embedding; otherwise embedQuery → search(topK,
  threshold) → grounded (with hits) or noMatches; any error → unavailable.
- rag_prompt.dart:
  - ragSystemInstruction: LocalMind is a general, helpful assistant first
    (complete answers, follow the requested format, Markdown). Only for
    messages that start with numbered excerpts: answer from them, cite [1],
    [2], say in one sentence when they do not cover the question, never
    invent facts about the user's documents.
  - buildRagPrompt(question, retrieval): numbered excerpts ("[1] From
    "<title>": …") followed by the question when grounded; otherwise send
    the user's message unchanged.
  - Pitfall we hit: if the prompt or system instruction mentions missing
    documents when nothing was retrieved, Gemma 4 E2B fixates on it and
    replies "I have not received any documents" instead of helping. The UI
    label already tells the user where the answer came from; keep the prompt
    clean. LocalMind must work as a normal chat app with an empty knowledge
    base.
- lib/features/knowledge_base/numeric_facts.dart: do not trust a 2B model
  with arithmetic (we saw 46,000 ÷ 132,000 come back as 35.30%). Read
  labelled values from the retrieved row lines, detect the question type
  (change between two rows → absolute and %; biggest/smallest change between
  consecutive rows; highest/lowest value), compute in Dart, and add the
  results to the prompt as "Verified calculations" that the model must copy,
  not recompute.
- Add answer rules to the system instruction: keep metrics apart (subscribers
  vs views vs revenue), do not mix monthly figures and totals, keep the order
  of events, give computed results, state only what the excerpts support,
  never invent values, write maths as plain text (no LaTeX — the Markdown
  view cannot render it), answer first then figures, calculation, citations.
- ChatController: retrieve → attach the Retrieval to the reply → send the
  prompt → stream. The model keeps the history, including old excerpts, so
  catch ContextLimitException: close the session, open a fresh one, ask again
  once, and mark the reply "history was reset".
- UI under every answer: source chips numbered like the citations (tap to
  read the passage and its match %) and a "From your documents" note
  reminding users the model can still be wrong; otherwise a "General
  knowledge" pill — neutral when the knowledge base is empty, yellow with an
  explanation when documents exist but none matched or search failed.
- The chat must read as a normal assistant: "How can I help?", general
  suggestions when there are no documents, document suggestions when there
  are.

Tests:
- Prompt builder, retriever (real database + fake embedder) and controller
  tests, including the context-limit reset.
- An end-to-end integration test with both real models: first, with an empty
  knowledge base, ask for a 10-day travel itinerary and check you get a long,
  real answer that does not talk about documents; then index notes with
  made-up facts (a meeting room name, a Wi-Fi network name) and check the
  answers contain them and cite [1]; an unrelated question must come back as
  noMatches and still be answered.

- An answer-accuracy evaluation on a fictional document with tables (the
  reference repo uses test/fixtures/project_northstar.dart and
  northstar_cases.dart): deterministic tests for table conversion, chunking
  and calculations; an on-device retrieval test (expected passage in the top
  4); an on-device answer test (required facts present, no contradicting
  percentages, no LaTeX). Run the answer test twice: the model samples.

Done when: the app answers from your own notes with sources, gets numbers
right, and is honest when it cannot.
````

---

## 7. Final application

````text
Milestone 7: complete the app. Tag: 07-final-app.

Build:
- File import with file_selector (official, desktop): .txt, .md, .markdown,
  UTF-8, up to 5 MB each. On macOS the dialog filter needs
  uniformTypeIdentifiers ('public.plain-text', 'net.daringfireball.markdown'),
  and the sandbox needs com.apple.security.files.user-selected.read-only in
  both entitlement files. Import files one by one and show a summary: added,
  already present, failed with reason.
- Conversation persistence in a separate conversations.db (sqlite3):
  conversations and messages, with each answer's retrieval outcome and sources
  stored as JSON (with the passage text, so sources still open after a
  document is deleted). The first question creates a conversation titled
  after it; save each finished exchange; saving must never break the chat.
- A conversation list beside the chat on wide windows (a dialog on narrow
  ones). Reopening a conversation shows it immediately; on the next question
  open a session and replay the last 6 questions and answers with
  InferenceChat.clearHistory(replayHistory: [Message.text(…)]). Do not replay
  old excerpts.
- Chat polish: Markdown answers with flutter_markdown_plus (it still reads the
  old flutter/material Theme, so pass an explicit MarkdownStyleSheet built
  from our theme), copy button, suggested questions when documents exist,
  "Add documents" when none do.
- Load the chat model at startup if installed (config flag) so the first
  question does not wait.
- Settings: model cards with install date and backend (GPU/CPU), storage used
  (FlutterEdgeAi.getStorageInfo() for models, the .db files for data), the
  storage location, and "Delete all conversations".

Verify and record:
- Offline: run the end-to-end RAG test with network.client removed.
- Performance: log ProcessInfo.currentRss at each stage and time model loads,
  answers and indexing. Put the numbers in the README. (We measured on an M1
  Pro: ~0.8 GB with Gemma loaded, ~1.1–1.3 GB with both models; Gemma loads
  in 1.5 s; answers in 0.5–1.3 s; 30 KB indexes in ~6 s.)

Testing tip: providers that call path_provider never finish in widget tests
(pumpAndSettle times out on the loading spinner). Override them, for example
the storage usage and conversation list providers.

Tests: conversation store round trip, chat persistence and history replay,
file import (good files, a duplicate, an unsupported extension, a non-UTF-8
file).

Done when: you can import files, ask questions, close the app, reopen it and
continue the conversation, all offline.
````

---

## 8. Brand design

````text
Milestone 8: apply the brand. Tag: 08-brand-design.

Brand direction:
- Positioning: a private knowledge workspace powered by local AI, not a
  chatbot. Tagline: "Your private, on-device AI assistant."
- Colours: primary blue #02569B, light blue #CCEEFD, green #CDE9CE,
  yellow #FFEAA9, coral #FFD6C9, background #FFFFFF, text #0B0D12.
- Typography: Google Sans. Visual style: minimal, clean, approachable.
- Principles: Private (data stays on device), Offline (works without
  internet), Local (on-device AI), Useful (understands your documents).
- Keep the workspace white; blue only for primary actions and the selected
  navigation item; pastels sparingly, for status.

My logo files are in assets/: <describe your files, e.g. a square symbol and
a horizontal logo with the wordmark>.

Build:
- Inspect the logo files before using them (alpha channel, background,
  margins). Write tool/generate_brand_assets.py (Pillow) that derives a
  trimmed transparent symbol, a trimmed wordmark, the macOS AppIcon set
  (16–1024 px; symbol on an opaque white rounded tile on Apple's 1024 grid)
  and the Windows app_icon.ico. Committed script = reproducible assets.
- Font: Google Sans is on Google Fonts under the OFL
  (github.com/google/fonts/tree/main/ofl/googlesans) as a variable font only.
  Flutter does not reliably map FontWeight to a variable wght axis, so
  generate static 400/500/600 instances with fontTools, subset to Latin,
  Greek and Cyrillic, and bundle them (the app must work offline — no runtime
  font downloads). Read OFL.txt and TRADEMARKS.md: modified versions must not
  be called "Google Sans", so rename the family (we used "LocalMind Sans") and
  keep OFL.txt next to the fonts.
- Theme: colour tokens in AppColors, ColorScheme overrides, buttons, inputs,
  list tiles (selected = light blue background, blue text), progress
  indicators. Darker text colours on each pastel for 4.5:1 contrast.
- A StatusPill and ToneIcon widget with tones info (light blue), success
  (green), warning (yellow), danger (coral), neutral — use them for model
  status, document status, device checks and answer grounding. Let pill
  labels ellipsize so they never overflow.
- Logo: wordmark in the sidebar (symbol when collapsed), wordmark and the
  four principles on the welcome screen, logo at the top of the README.

Check the design: if you cannot screenshot the running app, render screens
from a widget test — load the real fonts with FontLoader (your font plus
MaterialIcons-Regular.otf from the Flutter SDK cache), precache images with
tester.runAsync, and save RenderRepaintBoundary.toImage() as PNG. Review the
images, fix what looks off, then delete the test.

Done when: the app, its icon and the README all carry the brand, and tests
still pass.
````

---

## 9. Performance and resources

````text
Milestone 9: performance and resource management. Tag: 09-performance.

First measure, then build. Write an integration test that, for GPU and CPU,
loads Gemma and generates ~500 tokens, recording load time, time to first
token, tokens per second (count with the model's tokenizer:
InferenceChat.session.sizeInTokens) and CPU usage; and that loads 4K, 8K,
16K and 32K context windows and sends a ~6,000-token prompt to each,
recording the memory footprint. We measured on an M1 Pro: GPU ~48 tok/s at
~1 core, CPU ~31 tok/s at ~3 cores; 4K refuses the prompt, 8K answers it;
memory 4K ≈ 0.8 GB, 8K ≈ 1.6 GB full, 16K ≈ 2.5 GB, 32K ≈ 4.8 GB.

Pitfalls we hit:
- ProcessInfo.currentRss does not include GPU memory on Apple Silicon, so
  bigger windows looked free. Use flutter_edge_ai_diagnostics
  (memorySnapshot().anonymousBytes = phys_footprint) for real memory.
- Quitting a Flutter desktop app does not run Riverpod onDispose: models are
  never closed and an answer in progress is lost.

Build:
- Clean shutdown: AppLifecycleListener(onExitRequested: …) in the root
  widget. Stop generation and wait (with a timeout) for the exchange to be
  saved, close the chat session, unload both models, close the databases —
  only those that exist (ref.read(provider.exists)) — then return
  AppExitResponse.exit. Cap the whole thing (we use 8 s). Verify by
  launching the release binary from a terminal and quitting: it should log
  that it shut down.
- Context window from memory: read total RAM in main() and override a
  contextWindowProvider: 8,192 tokens with 16 GB or more, else 4,096.
- Token accounting in the chat controller with the tokenizer: instructions
  and replayed history when a session opens, then each prompt and answer.
  Usable room = window − 128 (LiteRT-LM's smallest prefill step for Gemma 4).
  Refuse a message that can never fit before sending it (say how long it is
  and the limit); start a fresh session before a message overflows the
  current one; keep ContextLimitException handling as a safety net. Show a
  context meter above the composer that warns at 80%.
- CPU usage: getrusage(RUSAGE_SELF) through dart:ffi (macOS/Linux) — CPU
  time ÷ wall time, 100% = one core. Null on Windows.
- Speed test (~64 tokens) at the end of onboarding and in Settings, stored in
  preferences. Ratings: ≥15 tok/s fast, ≥5 usable, below 5 slow. Do not
  hard-block a slow computer: explain and offer "Continue anyway".
- Settings → Performance: speed test with rating, last answer's tokens/s and
  CPU, memory in use, context window size.

Tests: context sizing by memory, rating and JSON round trip, token
accounting, too-long refusal, fresh session before overflow, prepareForExit,
real getrusage readings on the host, the slow-computer onboarding path.

Done when: quitting logs a clean shutdown, long conversations never fail
with an engine error, and Settings shows measured speed, CPU and memory.
````

---

## 10. Collapsible sidebar

````text
Milestone 10: collapsible sidebar with a gradient header. Tag:
10-sidebar-design.

Gradient "Red Horizon (Halftone)", left to right:
0% #0C0B0C, 25% #7A2621, 50% #D7585E, 75% #EEB0BD, 100% #C2C6CD.
Use it only as a header band behind the logo at the top of the sidebar; the
rest of the sidebar stays white with the brand blue for selection.

Build:
- AppColors.redHorizon as a LinearGradient with those stops.
- A header band (~72 px) in the gradient, with a subtle halftone dot screen
  painted on top (CustomPainter: white dots at low opacity whose radius
  shrinks towards the light end). Put the logo on the dark end in white:
  Image.asset(color: Colors.white, colorBlendMode: BlendMode.srcIn) turns
  the coloured symbol into a white one without a new asset.
- A collapse toggle at the bottom of the sidebar (double-arrow icon with a
  tooltip). Persist the choice in preferences through a small Riverpod
  Notifier. Below the narrow-window breakpoint, keep the sidebar collapsed
  and hide the toggle.
- Animate the width (AnimatedContainer ~220 ms, easeOutCubic) inside a
  ClipRect, and decide "icons only" from the actual width with a
  LayoutBuilder, so labels disappear before they would overflow.

Pitfall we hit: mid-animation the logo row was a few pixels too wide for
the band; wrap the app name in Flexible with TextOverflow.clip, and give
every label maxLines: 1 and softWrap: false.

Tests: collapse and expand with the toggle (and that preferences change),
a collapsed sidebar restored after a restart, narrow windows force icons and
hide the toggle.

Done when: the sidebar collapses smoothly, stays collapsed after a restart,
and the header shows the gradient with a white logo.
````

---

## Facilitator notes

- **Models are big.** Gemma is 2.6 GB. Ask attendees to download it before
  the workshop: run milestone 2's integration test with
  `--dart-define=ALLOW_MODEL_DOWNLOAD=true` (or check out
  `02-local-ai-integration` and download from the app). The model is shared by
  every later milestone, so it downloads once.
- **The first build downloads native libraries** (LiteRT-LM, sqlite-vec) and
  verifies their checksums. Do it on good Wi-Fi.
- **Good checkpoints for a live session:** after milestone 2 (first local
  answer), 5 (first semantic search) and 6 (first grounded answer with
  sources).
- **When an assistant invents an API**, point it at the package source in
  `~/.pub-cache/hosted/pub.dev/<package>-<version>/lib/` — every API in these
  prompts was verified there.
- **Expect version drift.** If a newer flutter_edge_ai is out, upgrade all
  flutter_edge_ai packages together (`flutter pub upgrade`, not one package)
  and re-read their changelogs.
