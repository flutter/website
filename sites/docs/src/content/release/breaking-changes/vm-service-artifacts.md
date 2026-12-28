---
title: Bundle Dart VM service artifacts for custom embedders and platforms
description: >-
  Custom Flutter engine embedders, out-of-tree platforms, and custom runners
  must bundle VM service snapshot artifacts for debug and profile builds.
---

{% render "docs/breaking-changes.md" %}

## Summary

The Flutter engine now uses the standalone modular Dart VM service
(`pkg/dart_runtime_service_vm`) by default instead of the legacy
`dart:vmservice_io` library bundled inside the core Dart VM snapshot.

Custom Flutter engine embedders, out-of-tree platforms, and custom build
scripts must bundle `vmservice_snapshot.dill` for debug builds and
`libvmservice_snapshot.{so,dll,dylib}` (or `VMService.framework` on Darwin)
for profile builds, or pass `--disable-vm-service`.
Release builds are unaffected.

## Background

Previously, the engine started the VM service from `dart:vmservice_io` in
the core Dart VM snapshot.
With `pkg/dart_runtime_service_vm`, the engine boots the VM service isolate
directly from mode-specific snapshot artifacts:

- **Debug (JIT)**: Loads `vmservice_snapshot.dill` from disk.
- **Profile (AOT)**: Loads the AOT-compiled VM service shared library
  (`libvmservice_snapshot.so`, `libvmservice_snapshot.dll`,
  `libvmservice_snapshot.dylib`, or `VMService.framework`).
- **Release**: Disables the Dart VM service and requires no artifacts.

Standard Flutter apps using `flutter run` and `flutter build` receive these
artifacts automatically.
Custom embedders, out-of-tree platforms, and custom native build scripts
that bypass `flutter_tools` packaging must supply the artifacts themselves.
Flutter provides no deprecation window for `dart:vmservice_io`, and
`sky_engine` no longer includes `vmservice_io.dart` ([PR 197757][]).

Without these artifacts, debugging, hot reload, and DevTools fail to start,
and the engine logs errors such as:

```plaintext
Could not load VM service kernel (vmservice_snapshot.dill). Searched paths: "..."
```

```plaintext
Could not prepare VM service isolate.
```

```plaintext
DartServiceIsolate::Startup failed: ...
```

## Migration guide

### Custom engine embedders and out-of-tree platforms

Update your build and packaging scripts for debug and profile builds.
Most embedders need packaging updates only, not C embedder API code changes.
Standard Flutter apps with custom CMake or Xcode scripts that bypass
`flutter_tools` packaging must apply the same debug and profile steps below.

#### Debug (JIT) builds

1. Obtain `vmservice_snapshot.dill` from one of these sources:
   - The `//flutter/shell/vmservice:vmservice_snapshot_dill` GN target or the
     engine artifact cache
     (`bin/cache/artifacts/engine/<platform>/vmservice_snapshot.dill`).
   - In Flutter releases after `3.52.0-0.1.pre`:
     `//flutter/shell/platform/embedder:flutter_engine`, debug
     `*-embedder.zip`, `FlutterEmbedder.framework.zip`
     (`Versions/A/Resources/vmservice_snapshot.dill`), `flutter build bundle`,
     or `flutter assemble copy_flutter_bundle`.
2. Copy `vmservice_snapshot.dill` into one of the directories searched at
   runtime:
   - `<assets_path>/` (configured via `FlutterProjectArgs.assets_path`)
   - `<dirname(application_kernel_asset)>/`
   - `<executable_dir>/`
   - `<executable_dir>/../`
   - The current working directory (or `/pkg/data/assets/` on Fuchsia)

On macOS, the engine does not search inside
`FlutterEmbedder.framework/Resources/`.
Embedders using `FlutterEmbedder.framework` must copy
`Versions/A/Resources/vmservice_snapshot.dill` into one of the searched
directories above.

Example packaging step before and after on macOS:

```sh
# Before: only FlutterEmbedder.framework and flutter_assets were copied.
cp -R FlutterEmbedder.framework MyApp.app/Contents/Frameworks/
```

```sh
# After: also copy vmservice_snapshot.dill into flutter_assets.
cp -R FlutterEmbedder.framework MyApp.app/Contents/Frameworks/
cp FlutterEmbedder.framework/Versions/A/Resources/vmservice_snapshot.dill \
  MyApp.app/Contents/Resources/flutter_assets/
```

#### Profile (AOT) builds

`*-embedder.zip` and `FlutterEmbedder.framework.zip` are published for debug
builds only. For profile builds:

1. Obtain the AOT VM service snapshot from
   `//flutter/shell/vmservice:vmservice_snapshot` (also pulled in by
   `//flutter/shell/platform/embedder:flutter_engine` in Flutter releases
   after `3.52.0-0.1.pre`) or from the platform-specific profile engine
   archives (`linux-*-flutter-gtk.zip`, `windows-*-flutter.zip`,
   `darwin-x64-profile/framework.zip`, `ios-profile/artifacts.zip`, or the
   Android profile engine JAR in `android-*-profile/artifacts.zip`).
2. Place the library on the system loader search path, or at one of these
   paths relative to `<executable_dir>/` or `<executable_dir>/../`:
   - **Linux and Android**: `libvmservice_snapshot.so` or
     `lib/libvmservice_snapshot.so`
   - **Windows**: `libvmservice_snapshot.dll` or
     `data\libvmservice_snapshot.dll`
   - **macOS and iOS**: `Frameworks/VMService.framework/VMService` or
     `libvmservice_snapshot.dylib`

To load the profile library from a custom path or filename, pass
`--aot-vmservice-shared-library-name` in
`FlutterProjectArgs.command_line_argv`:

```c
const char* command_line_argv[] = {
    "my_embedder",
    "--aot-vmservice-shared-library-name=/custom/path/libvmservice_snapshot.so",
};
FlutterProjectArgs args = {
    .struct_size = sizeof(FlutterProjectArgs),
    .command_line_argc = 2,
    .command_line_argv = command_line_argv,
};
```

#### Options and limitations

- **Disable the VM service:** If debugging, hot reload, and DevTools are
  not needed (or no prebuilt AOT VM service snapshot is available for a
  target), pass `--disable-vm-service` in
  `FlutterProjectArgs.command_line_argv`.
- **In-memory AOT snapshots:** `FlutterProjectArgs` in `embedder.h` does not
  expose fields to pass VM service snapshots from memory or through
  `FlutterEngineAOTData`. Embedders must provide the snapshot on disk at a
  searched path or build their own target.

To attach DevTools and DDS to a custom embedder once the VM service starts,
follow the [DDS and DevTools embedder guide][].

### Custom Dart and Fuchsia runners

Custom Dart runners and Fuchsia embedders that previously relied on
`dart:vmservice_io` or the `VMServiceIO_NotifyServerState` native binding
must:

1. Package `vmservice_snapshot.dill` (for example at
   `data/assets/vmservice_snapshot.dill` in non-product Fuchsia JIT runners)
   and `libvmservice_snapshot.so` (in non-product AOT runners).
2. Listen for VM service URI updates using
   `Dart_SetServiceServerStateCallback` from
   `third_party/dart/runtime/include/dart_tools_api.h` instead of
   `VMServiceIO_NotifyServerState`.

Register `Dart_SetServiceServerStateCallback` before service isolate startup
so the initial server address notification is not missed.

## Timeline

Landed in version: 3.52.0-0.1.pre<br>
In stable release: Not yet

## References

Documentation:

* [Custom Flutter engine embedders][]
* [DDS and DevTools embedder guide][]

Relevant issues:

* [Flutter issue 191966][]: Tracking issue for enabling
  `dart_runtime_service_vm`
* [Flutter issue 198285][]: Embedder packaging and documentation gaps
* [Dart SDK issue 64161][]: Modular VM service migration meta issue

Relevant PRs:

* [PR 197714][]: Enable modular VM service by default
* [PR 197757][]: Remove legacy `vmservice_io` sources from `sky_engine`
* [PR 198261][]: Bundle `vmservice_snapshot.dill` in `CopyFlutterBundle` and
  log missing kernel
* [PR 198287][]: Bundle VM service artifacts in embedder archives and
  document embedders

[Custom Flutter engine embedders]: {{site.repo.flutter}}/blob/main/docs/engine/Custom-Flutter-Engine-Embedders.md#dart-vm-service-artifacts
[DDS and DevTools embedder guide]: {{site.repo.flutter}}/blob/main/docs/engine/Using-the-Dart-Development-Service-(DDS)-and-Flutter-DevTools-with-a-custom-Flutter-Engine-Embedding.md
[Dart SDK issue 64161]: {{site.repo.dart-sdk}}/issues/64161
[Flutter issue 191966]: {{site.repo.flutter}}/issues/191966
[Flutter issue 198285]: {{site.repo.flutter}}/issues/198285
[PR 197714]: {{site.repo.flutter}}/pull/197714
[PR 197757]: {{site.repo.flutter}}/pull/197757
[PR 198261]: {{site.repo.flutter}}/pull/198261
[PR 198287]: {{site.repo.flutter}}/pull/198287
