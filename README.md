# LocalMind

A private, offline-first AI knowledge assistant for desktop, built with Flutter.

LocalMind will let you import your own documents and notes, index them locally
and ask questions about them using an on-device Gemma model. Nothing leaves
your computer.

This repository is built progressively as a hands-on workshop. Each milestone
is a Git tag you can check out and run. See
[docs/workshop-roadmap.md](docs/workshop-roadmap.md).

## Current status: Milestone 01 – Flutter setup

- Flutter desktop project (macOS, Windows, Linux)
- Riverpod for state management and dependency injection
- go_router routing with a persistent sidebar shell
- Light, minimal desktop theme
- Placeholder screens: Onboarding, Chat, Documents, Model
- Responsive sidebar that collapses to icons in narrow windows

No AI functionality is included yet.

## Requirements

| Tool | Version |
| --- | --- |
| Flutter | 3.50.1 stable or newer |
| Dart | 3.14 or newer |
| macOS | Xcode with macOS 12.0+ deployment target support |
| Windows | Visual Studio 2022 with "Desktop development with C++" |
| Linux | `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev` |

Run `flutter doctor` to check your setup.

## Getting started

```sh
git clone https://github.com/adityathakurxd/localmind.git
cd localmind
git checkout 01-flutter-setup   # optional: pin to this milestone
flutter pub get
flutter run -d macos            # or: -d windows, -d linux
```

## Development checks

```sh
dart format lib test
flutter analyze
flutter test
```

## Documentation

- [Architecture](docs/architecture.md)
- [Workshop roadmap](docs/workshop-roadmap.md)
- [Troubleshooting](docs/troubleshooting.md)
