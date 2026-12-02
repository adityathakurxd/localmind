# Architecture

LocalMind is a Flutter desktop app organised into app-level setup, features,
infrastructure services and shared UI.

```
lib/
  main.dart                       Initialises the AI engine, then runs the app
  app/
    app.dart                      MaterialApp.router, theme and router wiring
    router.dart                   Route paths and the routerProvider (go_router)
    theme/app_theme.dart          Brand palette and ThemeData
  core/
    constants/
      app_constants.dart          Layout and app-wide values
      ai_config.dart              Model choices, context window, thresholds
      knowledge_base_config.dart  Chunk size, overlap, batch size
    errors/error_messages.dart    Maps engine/download errors to UI messages
    utils/                        Byte and date formatting
  features/
    onboarding/
      onboarding_controller.dart  Current step, completion
      device_requirements.dart    Pure function: device report → checks
      onboarding_screen.dart
      widgets/                    Welcome, requirements and install steps
    chat/
      chat_controller.dart        Retrieve, prompt, stream; sources per reply
      chat_screen.dart
      widgets/                    Messages (Markdown), composer, sources,
                                  conversation list
    documents/
      documents_controller.dart   Import files, add notes, retry, delete, progress
      documents_screen.dart
      widgets/                    Add-note dialog, document tile
    knowledge_base/
      document_normalizer.dart    Markdown tables → self-contained row lines
      text_chunker.dart           Pure function: text → passages (section-aware)
      numeric_facts.dart          Exact arithmetic for numeric questions
      document_indexer.dart       Hash, chunk, embed, store, track status
      knowledge_retriever.dart    Question → relevant passages + outcome
      rag_prompt.dart             System instruction and prompt with excerpts
    model_management/
      model_controller.dart       Install / load / unload lifecycle, per ModelKind
      settings_screen.dart        Model cards, storage usage, data actions
      model_status_card.dart
  services/
    ai/
      local_model_service.dart    ModelKind and the shared model interface
      inference_service.dart      Gemma: chat sessions, streaming, speed test
      speed_test.dart             Speed test result, rating, answer stats
    embeddings/embedding_service.dart  EmbeddingGemma: document and query vectors
    device/device_info_service.dart  Platform, memory, disk and app memory
    device/process_usage.dart     CPU time via getrusage (dart:ffi)
    storage/app_preferences.dart  Onboarding and installed-model flags
    database/
      entities.dart               Document, chunk, embedded chunk, search hit
      knowledge_base_database.dart  SQLite schema, CRUD, vectors, KNN search
      conversation_store.dart     Saved conversations and messages
  shared/
    widgets/                      App shell, sidebar, page layout, empty state,
                                  brand logo, status pill
assets/
  brand/                          symbol.png, wordmark.png (generated)
  fonts/                          LocalMind Sans (Google Sans, OFL) + OFL.txt
  logo_square.png, logo_with_title.png   brand sources
tool/generate_brand_assets.py     Regenerates logos, app icons and fonts
```

Folders are only created once they contain code. Planned additions:

| Folder | Purpose | Milestone |
| --- | --- | --- |

## Layers

- **UI** (`features/*/…_screen.dart`, `widgets/`): widgets only. They watch
  Riverpod providers and call controller methods.
- **Application logic** (`features/*/…_controller.dart`): Riverpod
  `Notifier`s that hold UI state and coordinate services.
- **Infrastructure** (`services/*`): plain Dart classes that wrap a package,
  exposed through a `Provider` so tests can override them.

## On-device inference

```
ChatScreen ──▶ ChatController ──▶ InferenceService ──▶ FlutterEdgeAi
                                     │                  (LiteRT-LM engine)
ModelScreen ─▶ ModelController ──────┘
```

- `main()` calls `InferenceService.initialize()`, which registers
  `LiteRtLmEngine` with `FlutterEdgeAi.initialize`. Core registers no engine on
  its own.
- The model comes from the package's catalog: `LiteRtLmModels.gemma4E2bIt.generic`.
  The catalog pins the Hugging Face commit, file name, size and SHA-256, so
  the download is reproducible and verified.
- `installModel` downloads into the app's Application Support directory and
  makes it the active model. The engine remembers the active model across
  restarts.
- `loadModel` calls `FlutterEdgeAi.getActiveModel` with a 4096-token context
  window on the GPU backend; LiteRT-LM falls back to CPU if the GPU is not
  usable. Image and audio support are turned off to save memory.
- `openChat` returns a `ChatSession`, a small interface over the engine's
  `InferenceChat`. The engine keeps the conversation history, so the app
  sends only the new user message each turn and streams `TextResponse`
  tokens back.
- `ChatController` closes its session whenever the model stops being ready
  (unloaded or removed), and on dispose. `inferenceServiceProvider` closes the
  model when the provider scope is disposed.

### Model lifecycle

```
checking ─▶ notInstalled ─▶ downloading ─▶ loading ─▶ ready
               ▲   │             │            ▲         │
               │   └── error ◀───┘            │      unload
               │       (retry)            installed ◀──┘
               └──────── remove ◀─────────────┘
```

Download failures are typed (`DownloadException` with a sealed
`DownloadError`); `describeError` turns them into readable messages. The
engine retries transient network errors itself (up to 10 times) before
reporting a failure.

## Onboarding and persistence

```
/onboarding:  Welcome ─▶ Check device ─▶ Install model ─▶ Open LocalMind
                              │                              │
                              └──── Set up later ────────────┴─▶ /chat
```

- `AppPreferences` wraps `SharedPreferencesWithCache`. It is loaded in
  `main()` and injected by overriding `appPreferencesProvider`, so reads are
  synchronous everywhere, including the router.
- The router's `redirect` sends users to `/onboarding` until
  `onboarding_complete` is set, and away from it afterwards.
- `DeviceInfoService` reads total memory (`sysctl hw.memsize` on macOS,
  `/proc/meminfo` on Linux) and free disk space of the model directory (`df`
  on macOS and Linux). On Windows it calls `GlobalMemoryStatusEx` and
  `GetDiskFreeSpaceExW` in `kernel32.dll` directly through `dart:ffi`
  (`WindowsSystemInfo`): starting PowerShell would delay the first frame,
  because `main()` reads the memory before `runApp`, and can be blocked on
  managed PCs. A value it cannot read is null and shown as "could not be
  checked".
- `evaluateRequirements` is a pure function. Memory only ever warns; an
  unsupported processor or less free space than the model's size fail.
  Thresholds live in `AiConfig`.
- `ModelController` saves the installed model's file name and date after a
  successful install and clears them on removal. On startup it reconciles the
  saved status with the engine: files deleted outside the app are reported
  and the status is reset.

## Local vector database

### Options evaluated

| Option | Desktop support | Verdict |
| --- | --- | --- |
| `flutter_edge_ai_sqlite` 2.3 (+ `flutter_edge_ai_rag`) | macOS, Windows, Linux (and mobile, web) | **Chosen.** SQLite with the sqlite-vec `vec0` extension bundled per platform through Native Assets. KNN runs inside SQLite. Same ecosystem as the inference engine. Persists the embedding profile and refuses mismatched vectors. |
| `sqlite_vec` 0.1.7-alpha | partial | Alpha; the extension must be loaded by hand. |
| `sqlite3` + cosine similarity in Dart | yes | Simple, but every search reads every vector into Dart. |
| ObjectBox | yes | Fast HNSW index, but not SQLite and a separate data model. |

### Storage layout

```
<Application Support>/knowledge_base/
  knowledge.db   package:sqlite3       documents, chunks
  vectors.db     flutter_edge_ai_sqlite  vec0 table: chunk id → embedding
```

```sql
CREATE TABLE documents (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  source_path TEXT,
  content_hash TEXT NOT NULL UNIQUE,   -- SHA-256 of the text, for duplicates
  size_bytes INTEGER NOT NULL,
  status TEXT NOT NULL,                -- pending | indexing | indexed | failed
  chunk_count INTEGER NOT NULL DEFAULT 0,
  error_message TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
CREATE TABLE chunks (
  id TEXT PRIMARY KEY,                 -- '<documentId>:<index>'
  document_id INTEGER NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  chunk_index INTEGER NOT NULL,
  content TEXT NOT NULL
);
```

Each vector is stored under the chunk id with metadata
`{"document_id": "<id>"}`. `document_id` is a declared filter column, so
`removeWhere` can delete all vectors of a document in one statement.

- **Write order.** `saveChunks` writes vectors first, then the chunk rows in
  one transaction. A failure in either step removes that document's vectors
  again, so the two files stay consistent.
- **Search.** `searchVector` returns chunk ids with cosine similarity
  (1 = identical). The matching chunks and their document titles are then
  read from `knowledge.db` in one `IN (…)` query, keeping the KNN order.
- **Profiles.** The vector file is bound to `AiConfig.embeddingProfile`
  (EmbeddingGemma 2's profile id and 768 dimensions). Opening it with another
  profile fails instead of silently mixing vector spaces.
- `sqlite3` calls are synchronous. They are fast for a personal knowledge base;
  a very large library would move the database to a background isolate.

## Embeddings and indexing

### Embedding model evaluation

| Model | Format | Size | Notes |
| --- | --- | --- | --- |
| **EmbeddingGemma 2 Text 270M** | `.litertlm` | 165 MB | **Chosen.** Ungated, Apache 2.0, tokenizer inside the bundle, 768 dimensions, 1024-token input. Runs on LiteRT-LM, which the app already ships. |
| EmbeddingGemma 300M (v1) | `.tflite` + SentencePiece | 184 MB | Gated on Hugging Face (needs a token); 256-token input; needs `flutter_edge_ai_embeddings` for the tokenizer. |
| Gecko 110M | `.tflite` + tokenizer | ~110 MB | Smaller and English-only; lower retrieval quality. |
| MiniLM-class ONNX | `.onnx` | ~90 MB | Would add the ONNX Runtime engine as a second native dependency. |

### Two models, one lifecycle

`InferenceService` (Gemma) and `EmbeddingService` (EmbeddingGemma) both
implement `LocalModelService`. `ModelController` is a Riverpod family keyed by
`ModelKind`, so each model has its own install / load / remove state while
sharing one implementation. The engine keeps a separate "active" identity for
the chat model and the embedder, so the two never interfere.

### Indexing pipeline

```
text ─▶ trim ─▶ SHA-256 ─┬─ indexed duplicate ─▶ return it, add nothing
                         ├─ failed duplicate  ─▶ index it again
                         └─ new ─▶ insert (pending, text stored)
                                    ─▶ indexing ─▶ chunkText ─▶ embed in batches of 8
                                    ─▶ saveChunks (vectors + rows) ─▶ indexed
                                       any error ─▶ failed + message
```

- **Normalising** (`normalizeDocument`): Markdown tables become one line per
  row that repeats the table's caption and column names, e.g.
  `Historical growth, March 2026: Subscribers 12,200; Monthly Views 96,000.`
  A passage that contains a value always says what the value measures.
- **Chunking** (`chunkText`): every line stays a line. Markdown headings
  start a new chunk, and a section that needs several chunks repeats its
  heading in each, so passages never mix sections and always carry their
  context. Long lines split at sentences, then words; chunks are packed up to
  800 characters with up to 120 characters of overlap. 800 characters stay
  under EmbeddingGemma's 1024-token limit even for scripts where one
  character is about one token.
- **Task prefixes**: passages are embedded with `TaskType.retrievalDocument`,
  questions with `TaskType.retrievalQuery`, as EmbeddingGemma expects for
  search.
- **Status and retry**: schema v2 keeps each document's text, so a failed
  document can be retried without the original file. Progress is reported per
  batch to `indexingProgressProvider`.

## Retrieval-augmented generation

```
question
  │
  ├─▶ KnowledgeRetriever
  │     vectorCount == 0 ──────────────▶ emptyKnowledgeBase
  │     EmbeddingGemma (retrievalQuery) ─▶ sqlite-vec KNN, top 4, similarity ≥ 0.68
  │        hits ─▶ grounded   none ─▶ noMatches   error ─▶ unavailable
  │
  ├─▶ buildRagPrompt(question, retrieval)
  │     grounded:  "[1] From "Title": passage …
  │                 Verified calculations: … (exact, from numeric_facts)
  │                 Question: …"
  │     otherwise: the user's message, unchanged
  │
  └─▶ Gemma chat session (ragSystemInstruction) ─▶ streamed reply
        reply.retrieval ─▶ source chips + grounding note in the UI
```

- **Threshold.** Measured with EmbeddingGemma 2: questions score 0.79–0.86
  against the passage that answers them and 0.50–0.64 against unrelated text.
  `minSimilarity = 0.68` sits in the gap; `retrievalTopK = 4` keeps the prompt
  around 3,200 characters of context.
- **General assistant first.** `ragSystemInstruction` makes LocalMind a
  normal, helpful assistant; only messages that carry excerpts are answered
  from them, with [n] citations. Without relevant passages the question is
  sent unchanged: telling a small model that documents are missing makes it
  reply "I have not received any documents" instead of helping.
- **Exact arithmetic.** Gemma 4 E2B sets up calculations correctly but gets
  digits wrong (it gave 35.30% for 46,000 ÷ 132,000). `verifiedCalculations`
  reads labelled values from the retrieved table rows, recognises the
  question (change between two rows, largest step, highest/lowest), computes
  the answer in Dart and adds it to the prompt as "Verified calculations",
  which the model is told to copy. Questions without such data get none.
- **Answer rules** in `ragSystemInstruction`: keep metrics apart, do not mix
  monthly figures and totals, keep chronology, give calculated results, state
  only what the excerpts support, never invent values, plain-text maths (no
  LaTeX), answer first then figures, calculation and citations.
- **Honest labelling.** The UI never presents a general-knowledge answer as
  grounded: each reply carries its `RetrievalOutcome`, shown as a note under
  the answer. Grounded answers also remind the user that the model can make
  mistakes.
- **Context window.** The model keeps the conversation, including earlier
  excerpts. When a new turn no longer fits (`ContextLimitException`), the
  controller closes the session, opens a fresh one, re-asks the question and
  marks the reply with `historyWasReset`.

### Answer-accuracy evaluation

`test/fixtures/` holds a fictional document (Project Northstar, a YouTube
channel's growth strategy with tables) and 10 questions. Each layer is
tested on its own:

| Layer | Test | Runs on |
| --- | --- | --- |
| Table conversion, chunking, exact calculations | `test/answer_accuracy_test.dart` | host, deterministic |
| Retrieval: expected passage in the top 4 | `integration_test/answer_accuracy_test.dart` | device, EmbeddingGemma |
| Answers: required facts, no contradicting percentages, no LaTeX | same file | device, Gemma |

Before these changes, a Google Docs text export flattened the growth table
into one run-on line and Gemma confused 96,000 monthly views with
subscribers, named March instead of April, and misread why publishing
frequency was not increased. After: 10/10 answers correct in repeated runs.

## Conversations

`conversations.db` (package:sqlite3) sits next to the knowledge base:

```sql
CREATE TABLE conversations (id, title, created_at, updated_at);
CREATE TABLE messages (
  id, conversation_id REFERENCES conversations ON DELETE CASCADE,
  is_user, content, is_error,
  retrieval_outcome,   -- grounded | noMatches | emptyKnowledgeBase | unavailable
  sources,             -- JSON: chunk id, document, passage text, similarity
  history_reset
);
```

- The first question creates a conversation titled after it; each finished
  exchange is saved. Saving is best effort and never interrupts the chat.
- Sources are stored with the passage text, so they still open after the
  document is deleted.
- Reopening a conversation shows it immediately. When the next question is
  asked, a new model session is opened and the last 6 questions and answers
  are replayed with `InferenceChat.clearHistory(replayHistory:)`. Excerpts
  are not replayed, which keeps the context window free for new ones.

## Document import

`file_selector` opens the native file dialog, filtered to `.txt`, `.md` and
`.markdown` (with Uniform Type Identifiers on macOS). The sandboxed macOS app
has `com.apple.security.files.user-selected.read-only` so it can read the
files the user picks. Each file is checked (extension, 5 MB limit, valid
UTF-8) and indexed in turn; one bad file is reported and does not stop the
others.

## Performance and resources

### Shutting down

Quitting the app skips Riverpod's disposal, so `LocalMindApp` listens with
`AppLifecycleListener.onExitRequested` and runs `shutDown` (`app/app_shutdown.dart`)
before it allows the exit:

1. `ChatController.prepareForExit` stops an answer in progress and waits up
   to 5 s for it to be saved, then closes the model conversation.
2. Gemma and EmbeddingGemma are unloaded (`InferenceModel.close`,
   `EmbeddingModel.close`).
3. The knowledge base and conversation databases are closed.

Only resources that were actually opened are touched
(`ref.read(provider.exists)`), and the whole shutdown is capped at 8 s. On an
M1 Pro it takes about 60 ms. While the app runs, unloading or removing a
model closes it and its chat sessions the same way.

### Context window

`main()` reads the installed memory and sets `contextWindowProvider`:
8,192 tokens with 16 GB or more, otherwise 4,096
(`AiConfig.contextWindowFor`). Measured footprint on an M1 Pro: 4K ≈ 0.8 GB,
8K ≈ 0.8–1.6 GB, 16K ≈ 1.8–2.5 GB, 32K ≈ 3.2–4.8 GB.

`ChatController` counts tokens with the model's own tokenizer
(`ChatSession.countTokens`): instructions and replayed history when a
conversation opens, then each prompt (question plus excerpts) and answer.
LiteRT-LM keeps the last 128 positions for its prefill steps, so the usable
room is the window minus 128.

- A message that cannot fit even in a new conversation is refused before it
  is sent, with its size and the limit.
- A message that does not fit after earlier turns starts a fresh model
  conversation first (the reply is marked "history reset").
- `ContextLimitException` from the engine is still handled the same way as a
  safety net.
- `ContextMeter` shows the usage above the composer and warns at 80%.

### Speed and CPU

`InferenceService.runSpeedTest` generates up to 64 tokens for a fixed prompt
and measures time to first token, tokens per second (counted with the
tokenizer) and CPU usage. CPU time comes from `getrusage` through `dart:ffi`
(`services/device/process_usage.dart`): CPU time used ÷ wall time, so 100%
is one busy core (not available on Windows). Memory in use comes from
`flutter_edge_ai_diagnostics` (`phys_footprint` on macOS).

The speed test runs once at the end of onboarding and on demand in Settings;
its result is stored in `AppPreferences`. Ratings: 15+ tokens/s fast, 5–15
usable, below 5 slow. A slow computer gets a plain explanation and a
"Continue anyway" button rather than a block, so the user decides. Every
answer also records its speed and CPU (`ChatState.lastAnswer`), shown in
Settings → Performance.

### Other notes

- Model weights are memory-mapped by LiteRT-LM.
- The chat model loads at startup (`AiConfig.loadChatModelOnStartup`) so the
  first question does not wait; the embedder loads on first use (0.2 s).
- Embedding runs in the engine's worker, in batches of 8, so the UI stays
  responsive while indexing. About 140 ms per passage on the M1 Pro CPU.
- SQLite calls run on the UI isolate. They take well under a millisecond for
  a personal knowledge base; a very large library would move them to an
  isolate.
- Markdown is re-parsed for each streamed token of the visible answer only.

## Design system

LocalMind is a private knowledge workspace, not a chatbot: the workspace is
white, blue is reserved for primary actions and the selected navigation item,
and pastels mark status sparingly.

| Token (`AppColors`) | Value | Use |
| --- | --- | --- |
| `primary` | `#02569B` | Filled buttons, selected navigation, links, focus |
| `lightBlue` | `#CCEEFD` | Selected navigation background, info status, empty-state icons |
| `green` | `#CDE9CE` | Success: model ready, document indexed, checks passed, on-device badge |
| `yellow` | `#FFEAA9` | Warning: low memory, general-knowledge answers |
| `coral` | `#FFD6C9` | Failure: indexing or download errors |
| `background` | `#FFFFFF` | Workspace |
| `textPrimary` | `#0B0D12` | Text |

Text on each pastel uses a darker shade of the same hue (`onGreen`,
`onYellow`, `onCoral`) for at least 4.5:1 contrast. `StatusPill` and
`ToneIcon` (`shared/widgets/status_pill.dart`) are the only places pastels
are applied, through `StatusTone` (`info`, `success`, `warning`, `danger`,
`neutral`).

**Typography.** Google Sans, bundled so the app needs no network. It ships as
a variable font, and Flutter does not reliably map `FontWeight` to a variable
`wght` axis, so `tool/generate_brand_assets.py` creates static 400/500/600
instances, subset to Latin, Greek and Cyrillic (other scripts fall back to the
system font). Google's trademark notice asks that modified versions not be
called "Google Sans", so the family is renamed **LocalMind Sans**; the OFL and
copyright notices stay in the files.

**Sidebar.** The top of the sidebar is a band in the "Red Horizon" gradient
(`AppColors.redHorizon`: #0C0B0C → #7A2621 → #D7585E → #EEB0BD → #C2C6CD,
left to right) under a halftone dot screen (`_HalftonePainter`) that fades
out towards the light end. The logo sits on the dark end in white
(`BrandSymbol(color: Colors.white)` tints the PNG with `BlendMode.srcIn`).
The rest of the sidebar stays white with blue selection. A toggle collapses
it to a 72 px icon rail; `SidebarCollapsedNotifier` remembers the choice in
`AppPreferences`. Below 900 px window width it is always collapsed and the
toggle is hidden. The width animates, and the content switches to icons by
its actual width, so nothing overflows mid-animation.

**Logo.** The brain symbol stands on its own (compact sidebar, app icon) and
with the wordmark (expanded sidebar, onboarding, README). The app icon puts
the symbol on an opaque white rounded tile on Apple's 1024 px grid; the same
image produces the Windows `.ico`.

## State management

Riverpod 3 (`flutter_riverpod`) is used for both dependency injection and
state. Providers are written by hand, without code generation, to keep the
workshop setup simple. Controllers check `ref.mounted` after every `await`
before writing state.

## Navigation

`go_router` with a `StatefulShellRoute.indexedStack`:

- `/onboarding` is a full-screen route outside the shell.
- `/chat`, `/documents` and `/model` are shell branches that share the
  sidebar. Each branch keeps its own state when you switch between them.

Sidebar destinations in `shared/widgets/sidebar.dart` must stay in the same
order as the shell branches in `app/router.dart`.

## Material import

Flutter moved Material into the standalone `material_ui` package, and
`go_router` 18 depends on it. The app imports
`package:material_ui/material_ui.dart` rather than
`package:flutter/material.dart` so it shares one `Theme` type with its
dependencies.

## Platforms

Only desktop runners are included: `macos/`, `windows/` and `linux/`.

| Platform | Notes |
| --- | --- |
| macOS | 14.0 minimum (LiteRT-LM requirement), Apple Silicon only. The app is sandboxed with the `network.client` entitlement for the model download. |
| Windows | x64 only; LiteRT-LM has no Windows ARM64 build. |
| Linux | x64 and arm64. GPU inference needs a Vulkan driver; otherwise CPU. |
