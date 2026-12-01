# Troubleshooting

## macOS: "deployment target is set to 10.15, but the range of supported deployment target versions is 12.0 to …"

Recent Xcode versions no longer support macOS 10.15. LocalMind sets
`MACOSX_DEPLOYMENT_TARGET = 12.0` in `macos/Runner.xcodeproj`. If you
regenerate the macOS runner with `flutter create`, set it to 12.0 again.

## macOS release build: "FlutterMacOS does not contain architectures "arm64 x86_64""

Happens with Flutter 3.44 and Xcode 27. The `lipo` shipped with Xcode 27
rejects the multi-architecture `-verify_arch` call that older Flutter tools
make during `flutter build macos`. Debug builds are not affected.

Fix: use Flutter 3.50.1 or newer (`flutter upgrade`), then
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
