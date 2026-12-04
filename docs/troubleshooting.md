# Troubleshooting

## macOS: "deployment target is set to 10.15, but the range of supported deployment target versions is 12.0 to …"

Recent Xcode versions no longer support macOS 10.15. LocalMind sets
`MACOSX_DEPLOYMENT_TARGET = 12.0` in `macos/Runner.xcodeproj`. If you
regenerate the macOS runner with `flutter create`, set it to 12.0 again.

## macOS release build: "FlutterMacOS does not contain architectures "arm64 x86_64""

Happens with older Flutter stables (3.44, for example) on Xcode 27 or newer. The `lipo` shipped with Xcode 27
rejects the multi-architecture `-verify_arch` call that older Flutter tools
make during `flutter build macos`. Debug builds are not affected.

Fix: on Xcode 27 or newer, use Flutter 3.50.1 or newer (`flutter upgrade`), then
`flutter clean && flutter pub get`.

## `flutter upgrade` refuses: "Your flutter checkout has local changes"

Check what changed with `git -C "$(dirname "$(dirname "$(which flutter)")")" status`.
If it is only the SDK's own `pubspec.lock` (tools sometimes re-resolve it),
restore that file with `git checkout -- pubspec.lock` inside the SDK directory
and run `flutter upgrade` again. Avoid `--force` unless you know the changes
are disposable.

## `dart format` reports changes on a clean checkout

The formatter style follows your Dart SDK's language version. Use the Flutter
version listed in the README so formatting matches the repository.

## macOS: "The plugin "flutter_edge_ai_litertlm" requires a higher minimum macOS deployment version"

LiteRT-LM needs macOS 14. Both `macos/Podfile` (`platform :osx, '14.0'`) and
`MACOSX_DEPLOYMENT_TARGET` in `macos/Runner.xcodeproj` must be 14.0.

## Model download fails immediately on macOS

The app is sandboxed. Without `com.apple.security.network.client` in
`macos/Runner/DebugProfile.entitlements` and `Release.entitlements`, every
outbound connection is refused.

## Download stops part way

The engine retries transient errors up to 10 times. If it still fails, the
Model screen shows the reason and a Retry button. Partially downloaded files
are cleaned up by the engine.

## Model loads on CPU instead of GPU

LiteRT-LM tries the GPU first and falls back to the CPU when the GPU cannot be
used (for example Linux without a Vulkan driver). The Model screen shows the
backend in use. CPU inference works but is slower.

## `dlopen` / "library not found" (`libLiteRtLm`)

The native library is fetched by a build hook. Run
`flutter clean && flutter pub get` and build again with an internet
connection.

## Intel Macs and Windows on ARM

LiteRT-LM ships no native library for macOS x86_64 or Windows ARM64, so the
model cannot run there.

## Integration test hangs after removing entitlements

`flutter test integration_test -d macos` talks to the app through the Dart VM
service, which needs `com.apple.security.network.server`. Only remove
`network.client` when testing offline behaviour.

## Onboarding shows "Could not read the installed memory" or disk space

The device check runs `sysctl`/`df` (macOS, Linux) or calls the Windows API
directly (Windows). If a value cannot be read, it is reported as unknown and
you can still continue. Installation only stops when the disk is known to be too
small.

## Show the onboarding again

Delete the app's preferences: on macOS
`defaults delete com.adityathakur.localmind` (sandboxed builds keep them under
`~/Library/Containers/com.adityathakur.localmind/`). The model itself stays
installed and the onboarding detects it.

## Database tests: "Failed to load dynamic library 'vec0…'"

Host tests load sqlite-vec from `build/native_assets/<os>/`, which
`flutter test` creates by running the package build hooks. Run `flutter test`
(not `dart test`) and make sure the first run has an internet connection.

## "The knowledge base could not be opened"

The vector file is bound to one embedding model. If the embedding model in
`AiConfig` changes, the old `vectors.db` is refused. Delete the
`knowledge_base` folder in the app's Application Support directory and
re-import your documents.

## "The embedding model is not ready"

Adding a note needs EmbeddingGemma. Install or load it on the **Models** page
(or finish onboarding). Adding a note also loads it automatically when it is
installed.

## A document shows "Indexing failed"

The error is shown under the title. Fix the cause (for example, install the
embedding model) and click the retry button; the stored text is indexed again.

## "is already in your knowledge base"

Documents are de-duplicated by the SHA-256 of their trimmed text. Adding the
same text again with another title does nothing.

## Wrong numbers or mixed-up columns from documents with tables

Import documents as Markdown (Google Docs: File → Download → Markdown). Its
tables become one self-contained line per row, and its headings keep
sections apart. Plain-text exports put every table cell on its own line, so
the model cannot tell which number belongs to which column. Re-import a
document after upgrading so it is chunked with the current rules.

## The assistant talks about missing documents instead of answering

Without relevant passages, the question must reach the model unchanged and the
system instruction must not require documents (see `rag_prompt.dart`). Old
conversations keep their earlier replies in the model's memory; start a
**New chat** after upgrading.

## Answers say "No relevant passages in your documents"

Retrieval only uses passages with a cosine similarity of at least 0.68
(`KnowledgeBaseConfig.minSimilarity`). Rephrase the question with words from
your notes, or check that the document shows "Indexed" on the Documents page.
Lowering the threshold returns more, but less relevant, passages.

## Answers say the documents "could not be searched"

The embedding model is missing or failed to load. Install or load it on the
**Models** page.

## "The conversation got too long"

Each question adds retrieved passages to the model's memory. When the 4096
token window is full, LocalMind restarts the model's conversation and answers
the question again. Use **New chat** for unrelated topics.

## Import: ".pdf files are not supported" or "not UTF-8 text"

Only plain text and Markdown in UTF-8 can be imported. Export other formats
to text first, or re-save the file as UTF-8.

## The file dialog shows no files on macOS

The filter uses the plain-text and Markdown type identifiers. Files with an
unusual extension or type may be greyed out; rename them to `.txt` or `.md`.
If reading fails after choosing a file, check that
`com.apple.security.files.user-selected.read-only` is in both entitlement
files.

## Saved conversations do not appear

They are in `conversations.db` in the app's Application Support directory
(shown on the Settings page). Conversations are saved after each answer
finishes; a question that is still being answered when the app quits is not
saved.

## Regenerating logos, icons or fonts

```sh
python3 -m venv .venv && .venv/bin/pip install pillow fonttools
curl -L -o /tmp/GoogleSans.ttf \
  "https://raw.githubusercontent.com/google/fonts/main/ofl/googlesans/GoogleSans%5BGRAD,opsz,wght%5D.ttf"
.venv/bin/python tool/generate_brand_assets.py --google-sans /tmp/GoogleSans.ttf
```

Without `--google-sans` only the images and icons are regenerated. macOS may
cache the old Dock icon; run `flutter clean` and rebuild.

## Text in another script looks different from the rest

The bundled font covers Latin, Greek and Cyrillic. Other scripts (for example
Chinese, Arabic or Devanagari) are drawn with the system font.

## "This computer is slow for LocalMind"

The speed test after setup measured fewer than 5 tokens per second. LocalMind
still works, but answers take a long time. Close other heavy apps, make sure
the GPU is used (Settings → Performance shows the backend), or use a faster
computer. Run the test again from Settings at any time.

## "Your message is about N tokens"

The message alone does not fit the model's context window on this computer
(4,096 tokens, or 8,192 with 16 GB of memory or more). Shorten it, split it,
or import long text as a document so only the relevant passages are used.

## The context meter turns yellow

The conversation is over 80% of the window. The next question that does not
fit starts a fresh model memory; use **New chat** for a new topic.

## Windows: "Building with plugins requires symlink support"

Turn on Developer Mode (Settings → System → For developers) and build again.

## Windows on ARM (Snapdragon X): the model fails to load

LiteRT-LM has no Windows ARM64 library, so the build succeeds but loading the
model fails (`Failed to load dynamic library 'StreamProxy.dll'`). Onboarding
reports the platform as unsupported. Use an x64 PC or a Mac.

## Windows: the model fails to load or the embedder is slow

The engine opens its cache files through the ANSI code page and within the
260-character path limit. A Windows user folder with non-English letters, or
a very long path, can make loading fail or skip the cache (slower, more
memory). Use an account with an ASCII name and keep projects in a short path
such as `C:\dev\localmind`.

## Windows: answers run on the CPU although there is a GPU

The GPU backend uses DirectX 12 and needs `dxil.dll` and `dxcompiler.dll`
next to `localmind.exe` (the build puts them there) and a working GPU
driver. Otherwise LiteRT-LM silently uses the CPU. Settings shows the
backend in use; update the graphics driver.

## "Changed N dependencies" or version solving failures after checkout

Different milestones may use different package versions. After switching tags,
run:

```sh
flutter clean
flutter pub get
```

## Stale build output after a failed build

If a build keeps failing after you fix its cause, clear the build directory:

```sh
flutter clean && flutter pub get
```

## ListTile highlights not showing in custom containers

A `ListTile` paints on the nearest `Material` ancestor. Wrapping it in a
coloured `Container` hides selection and hover effects, and Flutter asserts in
debug mode. Use `Material(color: ...)` as the background instead, as the
sidebar does.
