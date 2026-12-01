# Architecture

LocalMind is a Flutter desktop app organised into app-level setup, features,
infrastructure services and shared UI.

```
lib/
  main.dart                       Initialises the AI engine, then runs the app
  app/
    app.dart                      MaterialApp.router, theme and router wiring
    router.dart                   Route paths and the routerProvider (go_router)
    theme/app_theme.dart          Colours and ThemeData
  core/
    constants/
      app_constants.dart          Layout and app-wide values
      ai_config.dart              Model choice, context window, system prompt
    errors/error_messages.dart    Maps engine/download errors to UI messages
    utils/format_bytes.dart
  features/
    onboarding/
      onboarding_controller.dart  Current step, completion
      device_requirements.dart    Pure function: device report → checks
      onboarding_screen.dart
      widgets/                    Welcome, requirements and install steps
    chat/
      chat_controller.dart        Chat state and streaming (Riverpod Notifier)
      chat_screen.dart
      widgets/                    Message list, composer
    documents/                    Document library (placeholder)
    model_management/
      model_controller.dart       Install / load / unload lifecycle
      model_screen.dart
      model_status_card.dart
  services/
    ai/inference_service.dart     The only code that calls Flutter Edge AI
    device/device_info_service.dart  Platform, memory and disk readings
    storage/app_preferences.dart  Onboarding and installed-model flags
  shared/
    widgets/                      App shell, sidebar, page layout, empty state
```

Folders are only created once they contain code. Planned additions:

| Folder | Purpose | Milestone |
| --- | --- | --- |
| `services/database/` | SQLite and vector storage | 04 |
| `features/knowledge_base/` | Indexing and retrieval logic | 05–06 |
| `services/embeddings/` | Local embedding model | 05 |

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
  `/proc/meminfo` on Linux, CIM via PowerShell on Windows) and free disk space
  of the model directory (`df` on macOS/Linux, `Get-PSDrive` on Windows). A
  value it cannot read is null and shown as "could not be checked".
- `evaluateRequirements` is a pure function. Memory only ever warns; an
  unsupported processor or less free space than the model's size fail.
  Thresholds live in `AiConfig`.
- `ModelController` saves the installed model's file name and date after a
  successful install and clears them on removal. On startup it reconciles the
  saved status with the engine: files deleted outside the app are reported
  and the status is reset.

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
