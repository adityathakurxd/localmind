# Workshop roadmap

Each milestone is a separate commit on `main` and a Git tag. Check out a tag to
start from that point:

```sh
git checkout <tag>
flutter pub get
```

| # | Tag | Status | Summary |
| --- | --- | --- | --- |
| 01 | `01-flutter-setup` | Done | Desktop project, Riverpod, routing, theme, app shell |
| 02 | `02-local-ai-integration` | Done | Gemma 4 E2B via Flutter Edge AI and LiteRT-LM, streaming chat |
| 03 | `03-onboarding-model-management` | Done | Onboarding, device checks, model download with progress |
| 04 | `04-local-vector-db` | Done | SQLite vector storage, schema, similarity search |
| 05 | `05-embeddings` | Done | Local embedding model, chunking, indexing status |
| 06 | `06-rag` | Done | Retrieval-augmented answers with source documents |
| 07 | `07-final-app` | Done | Document import, persistence, settings, polish |
| 08 | `08-brand-design` | Done | Logo, palette, Google Sans, app icons |
| 09 | `09-performance` | Done | Clean shutdown, context sizing and meter, speed test, CPU and memory |
| 10 | `10-sidebar-design` | Done | Collapsible sidebar with a Red Horizon gradient header |
| 11 | `11-windows-support` | Done | Windows fixes and platform-labelled workshop prompts |

## 01 – Flutter setup

Goal: a running desktop app with a clean architecture to build on.

- Desktop-only Flutter project (macOS, Windows, Linux).
- `ProviderScope` at the root; the router is exposed via `routerProvider`.
- `go_router` shell route with a sidebar for Chat, Documents and Model.
- Onboarding placeholder at `/onboarding` with a "Get started" button.
- Light theme with neutral colours, subtle borders and rounded corners.
- Sidebar collapses to icons below 900 px window width.
- Widget tests cover onboarding, navigation and the compact sidebar.

What to look at: `lib/app/router.dart`, `lib/shared/widgets/app_shell.dart`,
`lib/shared/widgets/sidebar.dart`.

## 02 – Local AI integration

Goal: run Gemma 4 E2B on device and chat with it.

- Packages: `flutter_edge_ai` (core API) and `flutter_edge_ai_litertlm`
  (LiteRT-LM engine). The engine's native library is downloaded and
  SHA-256-verified at build time.
- `InferenceService` is the only class that calls `FlutterEdgeAi`: initialise,
  install from the model catalog, load, open chats, unload, uninstall.
- `ModelController` drives the lifecycle: checking → not installed →
  downloading (progress, cancel) → loading → ready, with typed download errors
  and retry.
- `ChatController` keeps one `ChatSession`, sends each user message and
  streams tokens into the last message. Stop and New chat are supported.
- macOS: deployment target 14.0, `network.client` entitlement for the
  download.

Verified on an M1 Pro (16 GB): the model loads in about 1.3 s on the GPU and
answers a follow-up question using the earlier turn. Offline check: the
integration test was run with the `network.client` entitlement removed, so the
sandbox blocked all outbound connections, and inference still passed.

What to look at: `lib/services/ai/inference_service.dart`,
`lib/features/model_management/model_controller.dart`,
`lib/features/chat/chat_controller.dart`,
`integration_test/inference_test.dart`.

## 03 – Onboarding and model management

Goal: a first-run experience that explains LocalMind, checks the device and
installs the model.

- Three-step onboarding: welcome, device check, install.
- `DeviceInfoService` reads platform, memory and free disk space from the OS.
- `evaluateRequirements` turns that into pass / warning / fail checks. Low
  memory is a warning with an explanation and a "Download anyway" button, not
  a block.
- The install step shows download progress (percent and bytes), cancel,
  readable errors and retry, then loads the model.
- `AppPreferences` (`shared_preferences`) persists onboarding completion and
  the installed model; the router redirects based on it.

Verified on macOS (sandboxed app): the device check reads 16 GB memory and the
free space of the Application Support volume.

What to look at: `lib/features/onboarding/device_requirements.dart`,
`lib/services/device/device_info_service.dart`, `lib/app/router.dart`.

## 04 – Local vector database

Goal: store documents, chunks and embeddings locally and search them by
similarity.

- Evaluated SQLite vector options for desktop (see
  [architecture](architecture.md#local-vector-database)) and chose
  `flutter_edge_ai_sqlite` (sqlite-vec) for vectors with `sqlite3` for
  relational data.
- Entities: `KnowledgeDocument`, `DocumentChunk`, `EmbeddedChunk`, `SearchHit`.
- `KnowledgeBaseDatabase`: schema and migration, insert, retrieve, update
  status, delete, replace chunks, KNN search with a similarity threshold.
- Host tests use deterministic 4-dimensional vectors (one axis per topic) to
  check ranking, thresholds, deletion, replacement, persistence and profile
  protection. An on-device test checks the 768-dimensional profile inside the
  packaged app.
- The Documents screen now reads from the database.

What to look at: `lib/services/database/knowledge_base_database.dart`,
`test/knowledge_base_database_test.dart`.

## 05 – Embeddings

Goal: turn text into vectors on device and fill the knowledge base.

- Evaluated local embedding models (see
  [architecture](architecture.md#embedding-model-evaluation)) and chose
  EmbeddingGemma 2 Text 270M through LiteRT-LM's embedding backend.
- `EmbeddingService` is separate from the Gemma `InferenceService`; both share
  the `LocalModelService` interface and a per-model `ModelController`.
- `chunkText` splits documents into overlapping passages.
- `DocumentIndexer` hashes, de-duplicates, chunks, embeds in batches, stores
  vectors and tracks status; failures are recorded and can be retried.
- Documents page: add notes, see progress and status, retry, delete.
- Schema v2 stores the document text (a migration example).
- Markdown tables become one self-contained line per row (caption and column names repeated), and chunks follow document sections, so a value never loses what it measures.

Verified on an M1 Pro: a query about boiling noodles scores 0.77 against a
pasta passage and 0.55 against a Flutter passage; 20 paragraphs index into 4
passages in 0.7 s; the knowledge base returns the right document first.

What to look at: `lib/features/knowledge_base/`,
`lib/services/embeddings/embedding_service.dart`,
`test/document_indexer_test.dart`.

## 06 – Retrieval-augmented generation

Goal: answer questions from the user's documents, with sources.

- `KnowledgeRetriever` embeds the question with the query task prefix,
  searches sqlite-vec and classifies the result (grounded, no matches, empty,
  unavailable).
- `buildRagPrompt` numbers the passages; `ragSystemInstruction` tells Gemma
  to answer only from them, cite [n], and admit when they do not cover the
  question.
- Chat shows source chips (open the passage) and a note on every answer about
  where it came from and that the model can still be wrong.
- Context overflow restarts the model's conversation once, visibly.
- Exact arithmetic in Dart ("Verified calculations") and answer rules for numbers; a regression set on a fictional document with tables checks calculations, retrieval and answers separately.
- Without relevant passages the question is sent unchanged, so LocalMind still works as a general assistant. Sources are grouped by document.

Verified on an M1 Pro with both real models: "Which meeting room is the
offsite in?" → "…the Douro meeting room on the third floor [1]" from a made-up
note; an unrelated question retrieves nothing and is labelled as general
knowledge. Answers arrive in 0.5–1.3 s including retrieval.

What to look at: `lib/features/knowledge_base/knowledge_retriever.dart`,
`lib/features/knowledge_base/rag_prompt.dart`,
`lib/features/chat/chat_controller.dart`, `integration_test/rag_test.dart`.

## 07 – Final application polish

Goal: a complete, everyday-usable app.

- Document import with the native file dialog (`file_selector`): `.txt`,
  `.md`, `.markdown`, UTF-8, up to 5 MB; per-file summary of imported,
  duplicate and failed files.
- Conversation persistence (`conversations.db`) with sources; conversation
  list beside the chat; reopened chats replay recent turns into the model.
- Chat: Markdown answers (`flutter_markdown_plus` with a style sheet built
  from our `material_ui` theme), copy, suggested questions, knowledge-base
  aware empty states.
- Settings page: both models with install date and backend, storage usage and
  location, delete all conversations. The chat model loads at startup.
- Verified offline: the full RAG flow passes with the `network.client`
  entitlement removed. Memory and timings are recorded in the README.

What to look at: `lib/services/database/conversation_store.dart`,
`lib/features/chat/chat_controller.dart`,
`lib/features/documents/documents_controller.dart`.

## 08 – Brand design

Goal: carry the LocalMind brand into the app.

- Palette from the brand direction in `AppColors`, applied through the theme:
  white workspace, `#02569B` for primary actions and selected navigation,
  pastels only for status through `StatusPill` / `ToneIcon`.
- Google Sans bundled offline as LocalMind Sans (static, subset instances
  under the OFL).
- Logo in the sidebar (wordmark, or symbol when compact), onboarding and the
  README; generated macOS and Windows app icons.
- Onboarding presents the tagline and the four brand principles: Private,
  Offline, Local, Useful.
- `tool/generate_brand_assets.py` regenerates every derived asset from the two
  source logos and the Google Sans variable font.

What to look at: `lib/app/theme/app_theme.dart`,
`lib/shared/widgets/status_pill.dart`, `tool/generate_brand_assets.py`.

## 09 – Performance and resources

Goal: know what the model costs on each computer, and release it properly.

- Clean shutdown on quit through `AppLifecycleListener.onExitRequested`:
  stop and save the current answer, unload both models, close the databases.
- Context window sized from installed memory (8K with 16 GB or more, else
  4K), token accounting with the model's tokenizer, a context meter, refusal
  of messages that can never fit, and a fresh model memory before overflow.
- A speed test after setup and in Settings: tokens per second, first-token
  time and CPU usage (`getrusage` via `dart:ffi`). Slow computers get a
  warning with "Continue anyway".
- Settings → Performance: speed test, last answer's speed and CPU, memory in
  use (`flutter_edge_ai_diagnostics`), context window.
- `integration_test/performance_test.dart` benchmarks GPU and CPU and the
  context windows.

What to look at: `lib/app/app_shutdown.dart`,
`lib/features/chat/chat_controller.dart`,
`lib/services/device/process_usage.dart`.

## 10 – Collapsible sidebar

Goal: a more modern shell that gives the content more room.

- A collapse toggle at the bottom of the sidebar, animated, remembered in
  preferences; narrow windows stay collapsed and hide it.
- A "Red Horizon" gradient band with a halftone dot texture behind a white
  logo at the top of the sidebar; the rest stays white with blue selection.
- Widget tests for collapsing, restoring after restart and narrow windows.

What to look at: `lib/shared/widgets/sidebar.dart`,
`lib/shared/widgets/app_shell.dart`.

## 11 – Windows support

Goal: make the workshop work for Windows x64 attendees.

- Memory and free disk are read with `GlobalMemoryStatusEx` and
  `GetDiskFreeSpaceExW` through `dart:ffi` instead of PowerShell, which
  delayed the first frame and can be blocked on managed PCs.
- Windows shows the app as "LocalMind" (Runner.rc).
- The workshop prompts mark every platform-specific step [macOS only] or
  [Windows only], with Windows setup (Developer Mode, Visual Studio C++
  workload, x64 only), `-d windows` commands and a Windows offline check.
- Troubleshooting covers Windows on ARM, symlink errors, non-ASCII user
  folders, long paths and silent CPU fallback.

Not yet verified on a Windows machine: the reference app was built and
measured on macOS. Windows-only tests (`test/windows_system_info_test.dart`)
run on Windows and are skipped elsewhere.
