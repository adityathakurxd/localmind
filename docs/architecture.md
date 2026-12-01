# Architecture

LocalMind is a Flutter desktop app organised into app-level setup, features,
infrastructure services and shared UI.

```
lib/
  main.dart                 Entry point: wraps the app in a Riverpod ProviderScope
  app/
    app.dart                MaterialApp.router, theme and router wiring
    router.dart             Route paths and the routerProvider (go_router)
    theme/app_theme.dart    Colours and ThemeData
  core/
    constants/              App-wide configuration values
  features/
    onboarding/             Welcome screen (model setup arrives in M03)
    chat/                   Chat screen (local inference in M02, RAG in M06)
    documents/              Document library (import and indexing in M05/M07)
    model_management/       Model status and settings (M02/M03)
  shared/
    widgets/                App shell, sidebar, page layout, empty state
```

Folders are only created once they contain code. Planned additions:

| Folder | Purpose | Milestone |
| --- | --- | --- |
| `services/ai/` | LiteRT-LM engine and Gemma chat sessions | 02 |
| `core/errors/` | Typed errors surfaced to the UI | 02 |
| `services/database/` | SQLite and vector storage | 04 |
| `features/knowledge_base/` | Indexing and retrieval logic | 05–06 |
| `services/embeddings/` | Local embedding model | 05 |

## Layers

- **UI** (`features/*`, `shared/widgets`): widgets only. They read state from
  Riverpod providers and never talk to services directly.
- **Application logic** (`features/*` notifiers, added from M02): Riverpod
  `Notifier`s that coordinate services and expose UI state.
- **Infrastructure** (`services/*`): inference, database and embedding
  integrations behind plain Dart classes, provided through Riverpod.

## State management

Riverpod 3 (`flutter_riverpod`) is used for both dependency injection and
state. Providers are written by hand, without code generation, to keep the
workshop setup simple. The router itself is a provider (`routerProvider`) so
later milestones can add redirects based on app state, such as whether the
model is installed.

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

Only desktop runners are included: `macos/`, `windows/` and `linux/`. The
macOS deployment target is 12.0, the minimum supported by current Xcode.
