<p align="center">
  <img src="assets/brand/wordmark.png" alt="LocalMind" width="360">
</p>

<p align="center"><b>Your private, on-device AI assistant.</b></p>

# LocalMind

A private knowledge workspace powered by local AI, built with Flutter for
desktop.

LocalMind lets you import your own documents and notes, index them locally and
ask questions about them using an on-device Gemma model. Nothing leaves your
computer.

This repository is built progressively as a hands-on workshop. Each milestone
is a Git tag you can check out and run. See
[docs/workshop-roadmap.md](docs/workshop-roadmap.md).

## Features

- **Private and offline.** Gemma 4 E2B answers and EmbeddingGemma 2 indexes,
  both on device through Flutter Edge AI and LiteRT-LM. After the one-time
  model download, nothing needs the network.
- **Knowledge base.** Import `.txt`, `.md` and `.markdown` files (up to 5 MB
  each) or paste notes. Documents are chunked, embedded and stored in SQLite
  with sqlite-vec, with per-document indexing progress, retry, duplicate
  detection and delete.
- **Accurate numbers.** Markdown tables keep their column names when
  indexed, chunks follow document sections, and calculations (changes,
  percentages, largest and smallest values) are computed exactly in Dart
  before Gemma explains them. Import tables as Markdown for best results.
- **Answers with sources.** Questions are answered from the most relevant
  passages, with numbered citations, source chips that open the passage, and
  a clear note when an answer comes from general knowledge instead.
- **Conversations.** Chats are saved locally with their sources; reopen one
  and the model is reminded of the recent turns.
- **Polished chat.** Markdown answers, streaming with stop, copy, suggested
  questions, and a conversation list beside the chat on wide windows.
- **Settings.** Install, load, unload and remove each model, see install
  dates and the backend in use, storage usage and location, and delete
  saved conversations.
- **Onboarding.** Device check (platform, memory, disk) that explains rather
  than blocks, then a guided download of both models.

- **Performance aware.** A short speed test after setup rates the computer
  (slow machines get a clear warning and can continue), Settings shows speed,
  CPU and memory, the context window is sized to the machine's memory, a
  meter shows how full the conversation is, and quitting unloads the models
  cleanly.
- **Brand design.** LocalMind's logo, palette and Google Sans typography,
  with a white workspace, blue for primary actions and pastel status colours.
  A collapsible sidebar (remembered between launches) carries the logo on a
  "Red Horizon" gradient band.

Milestone history: desktop shell (01), on-device chat (02), onboarding (03),
vector database (04), embeddings (05), RAG (06), final app (07), brand
design (08), performance (09), collapsible sidebar (10). See the [roadmap](docs/workshop-roadmap.md).

## Requirements

| Tool | Version |
| --- | --- |
| Flutter | Any stable that ships Dart 3.14 or newer |
| Dart | 3.14 or newer (the pubspec requires `^3.14.0`) |
| macOS | macOS 14 or newer on Apple Silicon, Xcode, CocoaPods |
| Windows | Windows 10/11 **x64**, Visual Studio 2022 with "Desktop development with C++", **Developer Mode** on. Windows on ARM (Snapdragon X) is not supported: the inference engine has no ARM64 build. |
| Linux | x64 or arm64, `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev` |

We built and measured LocalMind on Flutter 3.50.1, but that is not a floor:
any stable with Dart 3.14 works. The one exception is macOS with **Xcode 27 or
newer**, where older Flutter tools fail `flutter build macos` on
`lipo -verify_arch` — there you do need Flutter 3.50.1 or newer. See
[troubleshooting](docs/troubleshooting.md).

The LiteRT-LM native library is downloaded automatically during the first
build (SHA-256 verified), so that build needs an internet connection.

The two models need about 2.8 GB of disk space and runs best with 8 GB of RAM or
more.

Run `flutter doctor` to check your setup.

## Getting started

```sh
git clone https://github.com/adityathakurxd/localmind.git
cd localmind
git checkout 08-brand-design      # optional: pin to this milestone
flutter pub get
flutter run -d macos              # or: -d windows, -d linux
```

On first launch, follow the onboarding to check your device and download the
models. Import files in **Documents**, then ask questions in **Chat**.

## Development checks

```sh
dart format lib test integration_test
flutter analyze
flutter test
```

`flutter test` builds the sqlite-vec library into `build/native_assets/`, and
the database tests load it from there.

On-device tests (with `ALLOW_MODEL_DOWNLOAD=true` they download missing models;
on Windows use `-d windows` instead of `-d macos`):

```sh
flutter test integration_test/inference_test.dart -d macos \
  --dart-define=ALLOW_MODEL_DOWNLOAD=true
flutter test integration_test/device_check_test.dart -d macos
flutter test integration_test/knowledge_base_test.dart -d macos
flutter test integration_test/embedding_test.dart -d macos \
  --dart-define=ALLOW_MODEL_DOWNLOAD=true
flutter test integration_test/rag_test.dart -d macos
flutter test integration_test/answer_accuracy_test.dart -d macos
flutter test integration_test/performance_test.dart -d macos
```

## Supported formats

Plain text (`.txt`) and Markdown (`.md`, `.markdown`), UTF-8 encoded, up to
5 MB per file. PDF and Office documents are not supported yet: they need a
text extraction library, which would add another native dependency.

## Resource usage

Measured on a MacBook Pro M1 Pro (16 GB, 8 cores) with
`integration_test/performance_test.dart`. Memory is the true footprint
(Activity Monitor's figure, GPU memory included).

| Gemma 4 E2B | GPU (Metal) | CPU |
| --- | --- | --- |
| Load | 1.3 s | 0.3–3.6 s |
| First token | 0.3–0.4 s | 0.4–0.9 s |
| Generation | ~48 tokens/s | ~31 tokens/s |
| Reading a long prompt | ~1,600 tokens/s | ~410 tokens/s |
| CPU while generating | ~100% (1 of 8 cores) | ~260–350% |

| Context window | Memory | 6,680-token prompt |
| --- | --- | --- |
| 4,096 tokens (under 16 GB of memory) | ~0.8 GB | refused, does not fit |
| 8,192 tokens (16 GB or more) | ~0.8 GB, ~1.6 GB when full | answered in 5.6 s |
| 16,384 tokens | ~1.8–2.5 GB | answered in 7.8 s |
| 32,768 tokens | ~3.2–4.8 GB | answered in 10.9 s |

A document question uses about 1,000–1,500 tokens (four excerpts plus the
answer), so a 4K window holds about 2–3 such turns and 8K about 5–6. When the
next question does not fit, LocalMind starts a fresh model memory and says
so; a single message too long for the window is refused before it is sent.

| Other operations | Time |
| --- | --- |
| Load EmbeddingGemma | 0.2 s |
| Retrieve + answer a question | 0.5–1.3 s |
| Index 30 KB of text (40 passages) | 5.6 s |

Disk: 2.75 GB for the models. A slower computer will see lower numbers: the
speed test after setup measures yours, and **Settings → Performance** shows
it with the speed and CPU of the latest answer.

## Licences

- Code: [Apache License 2.0](LICENSE). Build on it, fork it, ship it.
- Name and logo: the "LocalMind" name and the logo files in `assets/` are not
  part of that grant (Apache 2.0 §6 covers no trademarks). Rename and
  re-brand what you build from this.
- Fonts: `assets/fonts/LocalMindSans-*.ttf` are static, subset instances of
  [Google Sans](https://github.com/googlefonts/googlesans) under the
  [SIL Open Font License 1.1](assets/fonts/OFL.txt), renamed as a modified
  version.
- Models are downloaded at runtime and are not part of this repository:
  Gemma 4 E2B and EmbeddingGemma 2 (Apache 2.0).

## Documentation

- [Architecture](docs/architecture.md)
- [Workshop roadmap](docs/workshop-roadmap.md)
- [Workshop prompts](docs/workshop-prompts.md): build the app yourself with an
  AI coding assistant, one milestone at a time — or bring your own idea and
  have the assistant retarget every prompt to it
- [Troubleshooting](docs/troubleshooting.md)
