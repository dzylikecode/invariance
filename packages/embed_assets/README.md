# embed_assets

[English](README.md) | [中文](README_zh.md)

Tree-shakeable C23 `#embed` file assets and code generator for Dart.

## Features

- **Single-annotation declaration**: Mark `const` top-level variables or `static const` fields with `@EmbedAsset`, similar to `freezed`.
- **Unified generated part**: Generates a single `.g.dart` part file containing FFI bindings (`@Native` + `@RecordUse()`), `EmbedAssetSlice`, `embedAssetsRecordUseMapping`, and `_$<name>` constants without requiring `ffigen` or `libclang`.
- **Per-asset C23 `#embed` units**: Splits each asset into `src/embedded/<symbol>.c` so updating one file only recompiles that translation unit.
- **Zero-copy by default**: `EmbeddedFile.bytes` returns an unmodifiable zero-copy view backed by the native library's read-only data segment; call `clone()` when a mutable Dart-owned copy is needed.
- **Tree-shaking via `native_toolchain_c`**: Built-in `buildEmbedAssets` and `linkEmbedAssets` hooks strip unused assets during `dart build`.

## Prerequisites

- Dart SDK `^3.13.0` (uses primary constructors and `record_use`).
- A C compiler supporting C23 `#embed` (Clang 19+, GCC 15+, or MSVC 19.44+).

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

### 2. Run the generator

```bash
dart run embed_assets generate
dart run embed_assets generate --check
dart run embed_assets watch
dart run embed_assets clean
```

Options:

- `--root <dir>`: Package root directory (defaults to the current working directory).
- `--check`: With `generate`, verify generated files are up to date without writing to disk (exits non-zero on drift).
- `--debounce <dur>`: With `watch`, debounce interval for declaration edits (default: `200ms`).

Generated layout:

```text
<package_root>/
├── include/<pkg>_assets.h
├── src/embedded/<symbol>.c
└── lib/<source>.g.dart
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

`libraryName` defaults to `<packageName>_assets` in both hooks and the generator, and can be overridden when needed.

## Example

- [Embed resource files](../../example/embed/)

## Development

For coding agents:

- Keep the English and Chinese READMEs in sync.
