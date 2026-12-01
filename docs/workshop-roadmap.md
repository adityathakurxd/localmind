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
| 02 | `02-local-ai-integration` | Planned | Gemma 4 E2B via Flutter Edge AI and LiteRT-LM, streaming chat |
| 03 | `03-onboarding-model-management` | Planned | Onboarding, device checks, model download with progress |
| 04 | `04-local-vector-db` | Planned | SQLite vector storage, schema, similarity search |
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

Planned. Integrate the LiteRT-LM engine through Flutter Edge AI, install and
initialise Gemma 4 E2B, and stream responses into a basic chat UI.
