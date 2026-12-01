# LocalMind

A private, offline-first AI knowledge assistant for desktop, built with Flutter.

LocalMind lets you import your own documents and notes, index them locally and
ask questions about them using an on-device Gemma model. Nothing leaves your
computer.

This repository is built progressively as a hands-on workshop. Each milestone
is a Git tag you can check out and run. See
[docs/workshop-roadmap.md](docs/workshop-roadmap.md).

## Current status: Milestone 06 – Retrieval-augmented generation

- Questions in **Chat** are embedded, the most relevant passages are retrieved
  from the knowledge base, and Gemma answers from them with numbered citations
- Sources are shown under each answer; click one to read the passage
- Every answer says where it came from: your documents (with a reminder that
  the model can still make mistakes), or general knowledge when nothing
  relevant was found, the knowledge base is empty, or search is unavailable
- Numbers are computed exactly in Dart ("Verified calculations") and Markdown tables keep their column names, so answers about figures are reliable
- Without relevant documents LocalMind still works as a general chat assistant
- When retrieved context fills the model's window, the chat restarts the
  model's memory once and tells you

Earlier milestones: local embeddings and indexing (05); SQLite + sqlite-vec
knowledge base (04); onboarding (03); on-device Gemma chat (02); desktop
shell (01).

## Requirements

| Tool | Version |
| --- | --- |
| Flutter | 3.50.1 stable or newer |
| Dart | 3.14 or newer |
| macOS | macOS 14 or newer on Apple Silicon, Xcode, CocoaPods |
| Windows | Windows 10/11 x64, Visual Studio 2022 with "Desktop development with C++" |
| Linux | x64 or arm64, `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev` |

The LiteRT-LM native library is downloaded automatically during the first
build (SHA-256 verified), so that build needs an internet connection.

The two models need about 2.8 GB of disk space and runs best with 8 GB of RAM or
more.

Run `flutter doctor` to check your setup.

## Getting started

```sh
git clone https://github.com/adityathakurxd/localmind.git
cd localmind
git checkout 06-rag               # optional: pin to this milestone
flutter pub get
flutter run -d macos              # or: -d windows, -d linux
```

On first launch, follow the onboarding to check your device and download the
models. Add notes in **Documents** and chat in **Chat**.

## Development checks

```sh
dart format lib test integration_test
flutter analyze
flutter test
```

`flutter test` builds the sqlite-vec library into `build/native_assets/`, and
the database tests load it from there.

On-device tests (with `ALLOW_MODEL_DOWNLOAD=true` they download missing models):

```sh
flutter test integration_test/inference_test.dart -d macos \
  --dart-define=ALLOW_MODEL_DOWNLOAD=true
flutter test integration_test/device_check_test.dart -d macos
flutter test integration_test/knowledge_base_test.dart -d macos
flutter test integration_test/embedding_test.dart -d macos \
  --dart-define=ALLOW_MODEL_DOWNLOAD=true
flutter test integration_test/rag_test.dart -d macos
flutter test integration_test/answer_accuracy_test.dart -d macos
```

## Documentation

- [Architecture](docs/architecture.md)
- [Workshop roadmap](docs/workshop-roadmap.md)
- [Troubleshooting](docs/troubleshooting.md)
