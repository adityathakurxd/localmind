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
| 05 | `05-embeddings` | Planned | Local embedding model, chunking, indexing status |
| 06 | `06-rag` | Planned | Retrieval-augmented answers with source documents |
| 07 | `07-final-app` | Planned | Document import, persistence, settings, polish |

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

Planned.
