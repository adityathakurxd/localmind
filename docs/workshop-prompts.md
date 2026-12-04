# LocalMind workshop prompts

Build LocalMind, a private, offline knowledge assistant for desktop, with an AI
coding assistant, one milestone at a time.

These prompts were written after building the app end to end. Each one carries
what we learned: package versions that work together, the exact APIs, and the
pitfalls that cost time. They tell the assistant *what* to build and *what to
watch out for*, but still ask it to read the package docs and verify, because
versions move on.

LocalMind is the reference build, not the only one. The same ten milestones —
a local model, a vector database, embeddings, retrieval, a desktop app around
them — carry any private assistant over your own documents. Bring an idea,
write the six-line brief in [Bring your own idea](#bring-your-own-idea), and
have your coding agent retarget every prompt to it before you build.

## How to use them

1. Start an empty folder and open your AI coding assistant there — Claude
   Code, Antigravity, Cursor, Copilot, anything that can read and write files
   and run commands.
2. Decide what you are building: LocalMind as written, or your own idea. For
   your own idea, fill in the **Idea brief** in
   [Bring your own idea](#bring-your-own-idea) first — it takes five minutes
   and every later prompt reads from it.
3. Paste the **Project brief** first, with your idea brief inside it. If your
   assistant supports a project instructions file (for example `CLAUDE.md` or
   `AGENTS.md`), save the brief there instead so it applies to every prompt.
4. Building your own idea? Paste **0b. Retarget the prompts** next. The
   assistant rewrites the ten milestone prompts for your product, asks you
   what it cannot guess, and tells you which parts of your idea will not fit.
   Review its `docs/my-prompts.md` and build from that.
5. Paste one milestone prompt at a time. Let the assistant finish, check the
   result yourself (each prompt ends with a checklist), then move on.
6. Stuck or short on time? Check out the matching tag from the reference repo
   and continue from there — the tags hold LocalMind's code, so a retargeted
   build reads them as reference rather than continuing from them:

   ```sh
   git clone https://github.com/adityathakurxd/localmind.git
   git checkout 04-local-vector-db   # any milestone tag
   ```

| Prompt | Tag in the reference repo | You end up with |
| --- | --- | --- |
| 0. Project brief | — | Shared rules for every milestone |
| 0b. Retarget the prompts | — | The ten prompts rewritten for your own idea |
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
| — | `11-windows-support` | Windows fixes; these prompts with platform labels |

## Before you start

Everyone needs a Flutter stable that ships Dart 3.14 or newer (check with
`flutter --version`), about 3 GB of free disk space for the
models, 8 GB of RAM or more, and internet for the first build and the model
download. Then follow the column for your computer:

| | macOS | Windows |
| --- | --- | --- |
| Supported hardware | Apple Silicon (M1 or newer) | x64 (Intel or AMD), Windows 10 or 11 |
| **Not supported** | Intel Macs | **Windows on ARM** (Snapdragon X, Surface Pro X): the inference engine has no ARM64 build. Bring an x64 PC or a Mac. |
| Flutter version | Any stable with Dart 3.14+, but **3.50.1 or newer if you are on Xcode 27+** (older tools fail `flutter build macos` on `lipo -verify_arch`) | Any stable with Dart 3.14+ |
| Toolchain | Xcode and CocoaPods | Visual Studio 2022 with the **Desktop development with C++** workload |
| One-time setting | — | Turn on **Developer Mode** (Settings → System → For developers). Without it, builds fail with "Building with plugins requires symlink support". |
| Run and test with | `flutter run -d macos`, `-d macos` | `flutter run -d windows`, `-d windows` |
| Package source (for reading APIs) | `~/.pub-cache/hosted/pub.dev/` | `%LOCALAPPDATA%\Pub\Cache\hosted\pub.dev\` |

Run `flutter doctor` until your platform shows a green tick.

**Platform labels.** Steps marked **[macOS only]** or **[Windows only]** apply
only there; skip the ones for the other platform. Everything unmarked applies
to both. The prompts already contain these labels, so the assistant sees them
too.

**Windows tips before the workshop:**
- The first build downloads native libraries from `github.com`. On a
  corporate network, check that it is reachable.
- If your Windows user folder contains non-English letters (for example
  `C:\Users\Jürgen`), the AI engine may fail to load the model: it opens its
  cache paths in the old ANSI code page. Use an account with an ASCII name.
- Keep the project in a short path such as `C:\dev\localmind`: Windows'
  260-character path limit can affect the engine's cache files.

---

## Bring your own idea

LocalMind answers questions about your notes. The same machinery answers
questions about anything you can keep as text: field notes, a product's
support history, lecture transcripts, your own legal filings, a decade of
race logs. Pick a corpus you actually have and a question you actually ask of
it, and all ten milestones keep their shape — the names, the documents and
the wording are what change.

### Does your idea fit?

It fits when:

- The content is text you have, or can export as `.txt` or `.md`.
- A good answer is a passage with its source attached, not a prediction and
  not a calculation.
- It is useful to one person, on one computer, offline.
- A few hundred documents or fewer: enough that retrieval earns its place,
  small enough to index on a laptop during the workshop.

Leave it for another day when it needs:

- Live or private web data, or any hosted model. Nothing here calls the
  network after setup.
- Images, audio, video or scanned PDFs as the real content. Nothing in these
  milestones indexes anything but text.
- Accounts, sharing or more than one user. There is no server.
- Arithmetic to be right. A 2B model reads a table, it does not compute one;
  milestone 6 has to work around exactly this. Keep totals out of the promise.
- A bigger model. Gemma 4 E2B is what fits comfortably in 8 GB of RAM.

### Idea brief

Six lines is enough. It goes inside the project brief in prompt 0, and prompt
0b rewrites the milestones from it.

````text
My idea
- Product name: <one or two words>
- One line: <who it is for> can ask questions about <their documents> without
  anything leaving their computer.
- Documents: <what you will import — 20 lab notebooks as Markdown, 200
  exported support emails as text, a semester of lecture transcripts …>
- The five questions it must answer well: <list them; this is your test set>
- Where an answer must be exact: <quote the passage verbatim, name the source
  document, give the heading or date …>
- Out of scope for the workshop: <what you are deliberately not building>
````

The fourth line does the most work. If you cannot name five real questions and
say where their answers live, the idea is not ready — build LocalMind instead
and come back to it.

### What each milestone keeps, and what is yours

| Milestone | Keep as written | Yours to change |
| --- | --- | --- |
| 1. Flutter setup | Shell, routing, sidebar, theme tokens, platform setup | App name and window title, what the three destinations are called |
| 2. Local AI | Engine, model, service boundary, offline check | The system instruction, the first-run example prompt |
| 3. Onboarding | Device checks, download, persistence, redirects | Welcome copy: what your product is, why offline matters for it |
| 4. Vector database | Schema, sqlite-vec, profile binding, tests | Entity names, the metadata you want to filter on (author, date, case) |
| 5. Embeddings | Model, indexing queue, chunker structure | Chunk size and split rules for your document shape, the fixtures |
| 6. RAG | Retrieval, measured threshold, grounding states | Answer rules, citation style, refusal wording, your question set |
| 7. Final app | Import pipeline, conversations, settings | Accepted file types, suggested questions, empty states |
| 8. Brand design | Asset script, theme plumbing, font licence care | Name, palette, logo, tagline, principles |
| 9. Performance | Measurement harness, context sizing, shutdown | The numbers you quote in your README |
| 10. Sidebar | Collapse, persistence, animation | The gradient and the header treatment |

Nothing in the middle column is worth re-deriving: it is where the version
numbers, the verified APIs and the pitfalls live.

### Example ideas that fit

- **Fieldnote** — five seasons of ecology survey notes: "where did we last see
  the ringed plover, and in what weather?"
- **Runbook** — a team's incident postmortems: "what did we do the last time
  this alert fired at 3 am?"
- **Caselight** — a solo lawyer's own filings: "what have we argued about
  easements, and in which matter?"
- **Syllabus** — a semester of lecture transcripts and readings: "what did the
  lecturer actually say about the Coase theorem?"

---

## 0. Project brief

Paste this first, or save it as your assistant's project instructions file.

````text
We are building LocalMind: a private, offline-first AI knowledge assistant for
desktop, in Flutter and Dart. Users import their notes and documents; the app
embeds them locally, stores them in a local vector database, and answers
questions with an on-device Gemma model. Nothing leaves the computer.

My idea: if the block below is filled in, we are building that product
instead, on exactly this architecture. Keep the stack, the layering, the
testing approach and every pitfall in these prompts as written; change names,
domain language, document types, test data and user-facing copy to fit my
idea. If the block is empty, build LocalMind as described above.

My idea
- Product name:
- One line:
- Documents:
- The five questions it must answer well:
- Where an answer must be exact:
- Out of scope for the workshop:

We build it in milestones. Only work on the milestone I ask for. When it is
done, stop and wait for me.

Platforms: the app targets macOS (Apple Silicon) and Windows 10/11 x64. My
computer is: <macOS | Windows>. Steps marked [macOS only] or [Windows only]
apply only to that platform; do the ones for my platform and skip the others.
Run and test with `-d macos` on macOS and `-d windows` on Windows.

Stack (these versions are known to work together; check pub.dev for newer
compatible versions, but do not mix major versions of the flutter_edge_ai
packages):
- Flutter: any stable that ships Dart 3.14 or newer (we built on 3.50.1; on
  macOS with Xcode 27 or newer, 3.50.1+ is required). Desktop only: macOS,
  Windows, Linux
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
- Read the package README and source before using an API (macOS:
  ~/.pub-cache/hosted/pub.dev/, Windows: %LOCALAPPDATA%\Pub\Cache\hosted\
  pub.dev\). Do not invent classes, methods or parameters. If something
  cannot be verified, stop and tell me.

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

## 0b. Retarget the prompts to your idea

Skip this if you are building LocalMind. Otherwise paste it straight after the
project brief, with the milestone prompts available to the assistant: paste
them too, or point it at
`https://github.com/adityathakurxd/localmind/blob/main/docs/workshop-prompts.md`.

````text
Before we build anything, retarget this workshop's prompts to my idea.

You have my idea brief in the project brief, and the ten milestone prompts
from docs/workshop-prompts.md. Rewrite those prompts so they build MY
product, and write the result to docs/my-prompts.md with the same structure:
one fenced block per milestone, each self-contained enough that I can paste
it on its own, in the same order, with the same tags.

Change:
- Names: product name, window and app title, bundle identifier, and the names
  of screens, routes, services, entities and database files.
- Domain language and every user-facing string: onboarding copy, empty
  states, labels, suggested questions, error messages.
- The document shape: accepted file types and size limits, how a document is
  split into chunks, what metadata travels with a chunk, and what I can
  filter on.
- The model's instructions: milestone 2's system instruction and milestone
  6's answer rules, so answers come out the way my domain expects them —
  what to quote, how to cite, when to refuse.
- The test data: replace LocalMind's fixtures with fixtures that look like my
  corpus, and turn the five questions from my brief into milestone 6's
  end-to-end evaluation, with the answer I would accept for each.
- Milestone 8: my palette, logo, tagline and principles. If I have no brand
  yet, propose one and label it a proposal.

Keep exactly as written:
- Every package name and version, every API call, class and parameter.
- The layering (lib/app, lib/core, lib/features, lib/services, lib/shared)
  and the rule that widgets never call packages directly.
- Every "pitfall we hit" and every testing tip. They are facts about this
  stack, not about LocalMind, and they were paid for in debugging time.
- The [macOS only] and [Windows only] labels, except that you may drop the
  ones for the platform I am not on.
- The milestone boundaries, the tags, and a "done when" checklist per
  milestone — reworded for my product, no softer than the original.

Where my idea needs something the prompts do not cover (a new document type,
an extra metadata field, a different retrieval shape), add it to the
milestone it belongs to, say so in your summary, and keep it as small as it
can be.

Then tell me, briefly:
1. The retargeted milestones, one line each, saying what changed.
2. What my idea asks for that these milestones cannot carry. Be blunt: name
   what will not work offline, what this model cannot do, what will not fit
   the time, and what I should cut or substitute.
3. What you need from me before milestone 1 — document shape, metadata, the
   five questions. Ask; do not guess.

Write no application code yet. Stop after docs/my-prompts.md and the summary.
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
- [macOS only] Window title in macos/Runner/MainFlutterWindow.swift (also set
  a minimum window size there) and PRODUCT_NAME = LocalMind in
  macos/Runner/Configs/AppInfo.xcconfig.
- [Windows only] Window title in windows/runner/main.cpp
  (window.Create(L"LocalMind", …)), and FileDescription and ProductName =
  "LocalMind" in windows/runner/Runner.rc — that is the name Task Manager and
  file properties show. Keep the executable name (BINARY_NAME in
  windows/CMakeLists.txt) as is.

Pitfalls we hit:
- A ListTile inside a coloured Container asserts ("ListTile background color
  or ink splashes may be invisible"). Use Material(color: …) as the sidebar
  background instead.
- [macOS only] Current Xcode rejects the template's macOS 10.15 deployment
  target. Set MACOSX_DEPLOYMENT_TARGET to 12.0 in the Xcode project (it
  becomes 14.0 in milestone 2).
- [macOS only] Older Flutter stables (3.44, for example) cannot build macOS
  release apps with Xcode 27 or newer: lipo -verify_arch fails. On Xcode 27+
  use Flutter 3.50.1 or newer; on older Xcode any stable with Dart 3.14 is
  fine.
- [Windows only] "Building with plugins requires symlink support": turn on
  Developer Mode in Windows settings.

Tests: widget tests for onboarding → shell, sidebar navigation, and the
collapsed sidebar at a narrow window size.

Done when: analyze is clean, tests pass, `flutter build macos` [macOS only]
or `flutter build windows` [Windows only] succeeds, and the app opens on onboarding and navigates between the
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

Platform setup:
- The LiteRT-LM native libraries are downloaded at build time by a build hook
  (SHA-256 verified); the first build needs internet and github.com.
- [macOS only] Deployment target 14.0 in BOTH macos/Podfile (platform :osx,
  '14.0') and the Xcode project.
- [macOS only] Add com.apple.security.network.client to
  DebugProfile.entitlements and Release.entitlements, otherwise the sandboxed
  download fails.
- [Windows only] Nothing to configure: the build places LiteRtLm.dll,
  webgpu_dawn.dll, dxil.dll, dxcompiler.dll and friends next to the .exe, and
  no Visual C++ redistributable is needed. The GPU backend uses DirectX 12;
  without a working GPU driver LiteRT-LM silently falls back to the CPU, so
  show model.activeBackend in the UI.
- [Windows only] x64 only: on Windows on ARM the build succeeds but loading
  the model fails (no ARM64 LiteRT-LM library).

Tests:
- Unit tests for ModelController and ChatController with a fake
  InferenceService (override the provider).
- An integration test (integration_test/) that installs the model if allowed
  (--dart-define=ALLOW_MODEL_DOWNLOAD=true; run it with -d macos or
  -d windows), loads it, asks "What is the
  capital of France? Answer in one word." and then "And of Italy?" — the
  second answer proves the session keeps history.

Verify offline, after the model is installed:
- [macOS only] Remove only network.client from DebugProfile.entitlements and
  run the integration test again. Keep network.server: the test runner talks
  to the app through it, and without it the test hangs. Restore the file
  after.
- [Windows only] There is no sandbox entitlement to remove. Turn on airplane
  mode (or disconnect from the network) and run the integration test again;
  the test runner talks to the app over localhost, which keeps working.
  Airplane mode is the simplest and most reliable. If you prefer to stay
  online, block the built app's outbound traffic in an administrator
  PowerShell (if the test runner then cannot reach the app, use airplane
  mode instead):
  New-NetFirewallRule -DisplayName "LocalMind offline test" -Direction
  Outbound -Action Block -Program "<full path to build\windows\x64\runner\
  Debug\localmind.exe>"
  and remove it afterwards with
  Remove-NetFirewallRule -DisplayName "LocalMind offline test".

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
  - total RAM: [macOS only] `/usr/sbin/sysctl -n hw.memsize`; [Windows only]
    GlobalMemoryStatusEx from kernel32.dll through dart:ffi (MEMORYSTATUSEX,
    64 bytes, set dwLength first); Linux /proc/meminfo MemTotal
  - free disk of getApplicationSupportDirectory(): [macOS only] `df -Pk <dir>`;
    [Windows only] GetDiskFreeSpaceExW through dart:ffi (path as UTF-16 with
    package:ffi toNativeUtf16)
  - [Windows only] Do not start PowerShell for these: it delays the first
    frame by up to seconds (main() reads the RAM before runApp) and
    locked-down PCs may block it.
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
- An integration test that runs the real DeviceInfoService inside the app
  (on macOS this is the sandboxed app) and checks memory and disk are read.
- [Windows only] Host tests for the kernel32 readings, skipped on other
  platforms (skip: Platform.isWindows ? false : '…').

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
default. `flutter test` builds it into build/native_assets/<os>/ ([macOS only]
macos/libvec0.dylib, [Windows only] windows/vec0.dll, Linux linux/libvec0.so). Set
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

Your idea: the chunker is the part that has to fit your documents. Dated
entries, threaded emails, transcripts with speakers and legal clauses each
split differently, and a chunk that straddles two entries retrieves badly.
Tell the assistant what a single self-contained passage looks like in your
corpus, and keep the metadata you will want to filter on.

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
- [Windows only] EmbeddingGemma writes a weight cache next to the model in
  %LOCALAPPDATA%. If its path is longer than 260 characters or the user folder
  has non-ASCII letters, loading gets slower or fails, and the warning is
  invisible in release builds (no console). Consider
  LiteRtEmbeddingBackend(requireWeightCache: true) to turn it into a clear
  error.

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

Your idea: this is where the five questions from your idea brief become the
evaluation. Write them, with the answer you would accept, before you read the
model's output — and spell out your domain's answer rules (quote verbatim,
cite the source, refuse rather than infer) as explicitly as the rules below.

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
  UTF-8, up to 5 MB each. Import files one by one and show a summary: added,
  already present, failed with reason. Accept Windows line endings (\r\n).
  - [macOS only] The dialog filter needs uniformTypeIdentifiers
    ('public.plain-text', 'net.daringfireball.markdown'), and the sandbox
    needs com.apple.security.files.user-selected.read-only in both
    entitlement files.
  - [Windows only] The extensions in the XTypeGroup are enough; no
    permissions are needed. Notepad's "UTF-16" files are not UTF-8 and should
    be refused with a clear message.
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
- Offline: run the end-to-end RAG test offline, the same way as in milestone
  2 ([macOS only] network.client removed; [Windows only] airplane mode or the
  firewall rule).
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

Your idea: swap in your own name, palette, logo and principles. The parts
worth copying are the generated-asset script, the theme plumbing and the care
over the font licence; the LocalMind brand below is only an example of how
specific the direction has to be before an assistant can apply it.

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
  trimmed transparent symbol, a trimmed wordmark and both app icons.
  Committed script = reproducible assets.
  - [macOS only] macos/Runner/Assets.xcassets/AppIcon.appiconset, 16–1024 px:
    the symbol on an opaque white rounded tile on Apple's 1024 grid.
  - [Windows only] windows/runner/resources/app_icon.ico with 16, 24, 32, 48,
    64, 128 and 256 px images.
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
- [macOS only] ProcessInfo.currentRss does not include GPU memory on Apple
  Silicon, so bigger windows looked free. Use flutter_edge_ai_diagnostics
  (memorySnapshot().anonymousBytes = phys_footprint) for real memory.
- [Windows only] The same diagnostics call returns the commit charge, which
  reads higher than macOS figures because memory counts when allocated, not
  when touched. Closing a GPU model can leave ~360 MB of commit behind for a
  while (flutter_edge_ai issue #749); measure after a few seconds.
- Quitting a Flutter desktop app does not run Riverpod onDispose: models are
  never closed and an answer in progress is lost.

Build:
- Clean shutdown: AppLifecycleListener(onExitRequested: …) in the root
  widget. Stop generation and wait (with a timeout) for the exchange to be
  saved, close the chat session, unload both models, close the databases —
  only those that exist (ref.read(provider.exists)) — then return
  AppExitResponse.exit. Cap the whole thing (we use 8 s). Verify that it
  logs a clean shutdown:
  - [macOS only] Launch the release binary from a terminal
    (build/macos/Build/Products/Release/LocalMind.app/Contents/MacOS/
    LocalMind) and quit with Cmd+Q.
  - [Windows only] A release .exe has no console, so print() output is
    invisible. Use `flutter run -d windows`, then close the window; the log
    appears in the terminal.
- Context window from memory: read total RAM in main() and override a
  contextWindowProvider: 8,192 tokens with 16 GB or more, else 4,096.
- Token accounting in the chat controller with the tokenizer: instructions
  and replayed history when a session opens, then each prompt and answer.
  Usable room = window − 128 (LiteRT-LM's smallest prefill step for Gemma 4).
  Refuse a message that can never fit before sending it (say how long it is
  and the limit); start a fresh session before a message overflows the
  current one; keep ContextLimitException handling as a safety net. Show a
  context meter above the composer that warns at 80%.
- CPU usage: CPU time ÷ wall time, 100% = one core.
  - [macOS only] getrusage(RUSAGE_SELF) through dart:ffi (also works on
    Linux).
  - [Windows only] getrusage does not exist. Either show "not available"
    (what the reference repo does) or call GetProcessTimes from kernel32.dll
    through dart:ffi and add kernel and user time.
  Skip the host CPU test on platforms where it is not measured.
- Speed test (~64 tokens) at the end of onboarding and in Settings, stored in
  preferences. Ratings: ≥15 tok/s fast, ≥5 usable, below 5 slow. Do not
  hard-block a slow computer: explain and offer "Continue anyway".
- Settings → Performance: speed test with rating, last answer's tokens/s and
  CPU, memory in use, context window size.

Tests: context sizing by memory, rating and JSON round trip, token
accounting, too-long refusal, fresh session before overflow, prepareForExit,
real CPU-time readings on the host (skipped where not measured), the
slow-computer onboarding path. Run the benchmark with -d macos or -d windows.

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

- **Run the idea round early.** Ten minutes before milestone 1: everyone
  writes the six-line idea brief and reads it to one other person. The
  question that sorts the ideas is "name five questions you would ask it, and
  say where the answers live". Anyone who cannot builds LocalMind — that is a
  fine outcome, not a failure.
- **Retargeting costs a round.** Budget 15 minutes for prompt 0b and its
  review; the assistant usually comes back with two or three questions about
  document shape before it can finish.
- **Steer scope, not ambition.** The overreach is always the same: scanned
  PDFs and images, live data, and numbers that must add up. Catch it in the
  idea round, because milestone 6 is where it surfaces as a bad answer.
- **Retargeted builds cannot fall back on the tags.** The tags hold
  LocalMind's code. Tell attendees the tags are reference to read and a
  LocalMind checkpoint to restart from, not a checkpoint for their own
  product. Pairing one LocalMind build with one retargeted build in each pair
  keeps a working checkout on the table.
- **Models are big.** Gemma is 2.6 GB. Ask attendees to download it before
  the workshop: run milestone 2's integration test with
  `--dart-define=ALLOW_MODEL_DOWNLOAD=true` (or check out
  `02-local-ai-integration` and download from the app). The model is shared by
  every later milestone, so it downloads once.
- **The first build downloads native libraries** (LiteRT-LM, sqlite-vec) and
  verifies their checksums. Do it on good Wi-Fi.
- **Windows attendees:** check before the day that the machine is x64 (not
  Windows on ARM), Visual Studio 2022 has the C++ workload, Developer Mode is
  on, and `flutter doctor` is green. Windows on ARM laptops cannot run the
  model at all; pair those attendees with someone or have them use a Mac.
- **Platform labels:** every [macOS only] step has a [Windows only]
  counterpart (or none is needed). If an assistant starts editing
  entitlements or a Podfile on Windows, point it back at the label.
- **Good checkpoints for a live session:** after milestone 2 (first local
  answer), 5 (first semantic search) and 6 (first grounded answer with
  sources).
- **When an assistant invents an API**, point it at the package source
  (macOS `~/.pub-cache/hosted/pub.dev/<package>-<version>/lib/`, Windows
  `%LOCALAPPDATA%\Pub\Cache\hosted\pub.dev\<package>-<version>\lib\`) —
  every API in these prompts was verified there.
- **Verification so far:** the reference app was built and measured on an
  Apple Silicon Mac. The Windows steps come from the package documentation
  and Flutter's Windows docs; run through them once on a Windows x64 laptop
  before the workshop.
- **Expect version drift.** If a newer flutter_edge_ai is out, upgrade all
  flutter_edge_ai packages together (`flutter pub upgrade`, not one package)
  and re-read their changelogs.
