# LocalMind

A private, offline-first AI knowledge assistant for desktop, built with Flutter.

LocalMind lets you import your own documents and notes, index them locally and
ask questions about them using an on-device Gemma model. Nothing leaves your
computer.

This repository is built progressively as a hands-on workshop. Each milestone
is a Git tag you can check out and run. See
[docs/workshop-roadmap.md](docs/workshop-roadmap.md).

## Current status: Milestone 02 – Local AI integration

- On-device inference with [Flutter Edge AI](https://pub.dev/packages/flutter_edge_ai)
  and the LiteRT-LM engine (`flutter_edge_ai_litertlm`)
- Gemma 4 E2B instruction-tuned model (`gemma-4-E2B-it.litertlm`, 2.59 GB),
  downloaded on demand, never bundled with the app
- Model screen: download with progress, cancel, retry, load, unload and remove
- Basic chat: multi-turn conversation with streamed replies and a stop button
- Works offline once the model is installed

Earlier milestones: Flutter desktop shell with Riverpod, go_router and a light
theme (01).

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

The model needs about 2.6 GB of disk space and runs best with 8 GB of RAM or
more.

Run `flutter doctor` to check your setup.

## Getting started

```sh
git clone https://github.com/adityathakurxd/localmind.git
cd localmind
git checkout 02-local-ai-integration   # optional: pin to this milestone
flutter pub get
flutter run -d macos                   # or: -d windows, -d linux
```

In the app, open **Model**, click **Download model**, then chat in **Chat**.

## Development checks

```sh
dart format lib test integration_test
flutter analyze
flutter test
```

On-device inference test (downloads the model if it is missing):

```sh
flutter test integration_test/inference_test.dart -d macos \
  --dart-define=ALLOW_MODEL_DOWNLOAD=true
```

## Documentation

- [Architecture](docs/architecture.md)
- [Workshop roadmap](docs/workshop-roadmap.md)
- [Troubleshooting](docs/troubleshooting.md)
