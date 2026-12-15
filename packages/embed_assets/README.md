# embed_assets

[English](README.md) | [中文](README_zh.md)

Tree-shakeable C23 `#embed` file assets and `build_runner` generator for Dart.

## Features

- **Single-annotation declaration**: Mark `const` top-level variables or `static const` fields with `@EmbedAsset`, similar to `freezed`.
- **1-to-3 file output via `build_runner`**: By default, each annotated `lib/<name>.dart` emits `lib/<name>.g.dart`, `include/<name>.h`, and `src/<name>.c` without requiring a custom CLI, `ffigen`, or `libclang`.
- **Zero-copy by default**: `EmbeddedFile.bytes` returns an unmodifiable zero-copy view backed by the native library's read-only data segment; call `clone()` when a mutable Dart-owned copy is needed.
- **Tree-shaking via `native_toolchain_c`**: Built-in `buildEmbedAssets` and `linkEmbedAssets` hooks strip unused assets during `dart build`.

## Prerequisites

- Dart SDK `^3.13.0` (uses primary constructors and `record_use`).
- A C compiler with C23 `#embed` support. The example has been tested with Apple Clang 21.

## Installation

Add these dependencies to the package that declares the assets, then run `dart pub get`.

```yaml
dependencies:
  embed_assets: ^0.2.0
  hooks: ^2.2.0

dev_dependencies:
  build_runner: ^2.16.1
```

**Upgrading from 0.1.0** — Run `dart run embed_assets clean` before upgrading to remove the old generated files. If you have already upgraded, remove only the old generated header in `include/` and generated C files in `src/embedded/`. Replace the old CLI command in your scripts with `dart run build_runner build`. Existing `@EmbedAsset` declarations can stay as they are.

## Usage

### 1. Declare embedded files

Add `import 'package:embed_assets/embed_assets.dart';` and `part '<file>.g.dart';`:

```dart
import 'package:embed_assets/embed_assets.dart';

export 'package:embed_assets/embed_assets.dart' show EmbeddedFile;

part 'assets.g.dart';

abstract final class RawAssets {
  @EmbedAsset('assets/model.onnx')
  static const model = _$model;

  @EmbedAsset('assets/robot.xml', symbol: 'custom_robot_xml')
  static const robotXml = _$robotXml;
}
```

Read the embedded bytes synchronously:

```dart
final size = RawAssets.model.length;        // Byte length without view allocation
final view = RawAssets.model.bytes;         // Zero-copy read-only Uint8List
final mutable = RawAssets.model.clone();    // Mutable Dart-owned heap copy
```

### 2. Run `build_runner`

```bash
dart run build_runner build
dart run build_runner watch
```

The default layout for `lib/assets.dart` is shown below.

```text
<package_root>/
├── include/assets.h
├── src/assets.c
└── lib/assets.g.dart
```

### 3. Configure hooks (`native_toolchain_c`)

```dart
// hook/build.dart
import 'package:embed_assets/hooks.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) => build(
  args,
  (input, output) => buildEmbedAssets(
    input: input,
    output: output,
    assetName: 'assets.dart',
  ),
);
```

```dart
// hook/link.dart
import 'package:embed_assets/hooks.dart';
import 'package:hooks/hooks.dart';
import 'package:my_pkg/assets.dart' show embedAssetsRecordUseMapping;

void main(List<String> args) => link(
  args,
  (input, output) => linkEmbedAssets(
    input: input,
    output: output,
    assetName: 'assets.dart',
    recordUseMapping: embedAssetsRecordUseMapping,
  ),
);
```

Set `assetName` to the Dart library path relative to `lib/`. Both hooks default to `libraryName: '<packageName>_assets'`. If you have several annotated libraries, call both helpers for each library with a distinct `libraryName` and pass that library’s `embedAssetsRecordUseMapping` to the link helper.

### 4. Customize native output directories (optional)

Set either or both options in the consuming package’s `build.yaml`. The defaults are `include` for headers and `src` for C sources. Use POSIX paths relative to the package root, without `..` segments.

```yaml
targets:
  $default:
    builders:
      embed_assets:
        options:
          output_header_dir: native/include
          output_source_dir: native/src
```

The hooks do not read `build.yaml`. They derive the default C file and header search directory from `assetName`. For example, `assets.dart` maps to `src/assets.c` and `include`, while `models/assets.dart` maps to `src/models/assets.c` and `include/models`. To use the directories above, add these arguments to both `buildEmbedAssets` and `linkEmbedAssets`.

```dart
sources: const ['native/src/assets.c'],
includes: const ['native/include'],
```

Both helpers pass the optional `List<String>` arguments to `CLibrary`. Each list replaces its default. In `sources`, list the generated C file and any extra C files you want to compile. In `includes`, list the directories containing the headers. All paths are relative to the package root. The [example](../../example/embed/hook/paths.dart) shares both lists between hooks.

After changing directories, run `dart run build_runner build` again. The builder preserves subdirectories under `lib/`. For `lib/models/assets.dart`, use `sources: const ['native/src/models/assets.c']` and `includes: const ['native/include/models']` so the compiler can find `assets.h`. The Dart part stays at `lib/models/assets.g.dart`.

## Example

- [Embed resource files](../../example/embed/)

## Development

For coding agents:

- Keep the English and Chinese READMEs in sync.
