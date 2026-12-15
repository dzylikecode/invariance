# embed_assets

[English](README.md) | [中文](README_zh.md)

Tree-shakeable C23 `#embed` file assets and `build_runner` generator for Dart.

## Features

- **Single-annotation declaration**: Mark `const` top-level variables or `static const` fields with `@EmbedAsset`, similar to `freezed`.
- **1-to-3 file output via `build_runner`**: Each annotated `lib/<name>.dart` emits `lib/<name>.g.dart`, `include/<name>.h`, and `src/<name>.c` without requiring a custom CLI, `ffigen`, or `libclang`.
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

Generated layout for `lib/assets.dart`:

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

## Example

- [Embed resource files](../../example/embed/)

## Development

For coding agents:

- Keep the English and Chinese READMEs in sync.
