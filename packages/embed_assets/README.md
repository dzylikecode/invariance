# embed_assets

[English](README.md) | [中文](README_zh.md)

Embed files in Dart apps with C23 `#embed` and `build_runner`. Tree shaking removes unused assets from the compiled app.

## Features

- **Declare each asset with one annotation.** Mark a top-level `const` variable or a `static const` field with `@EmbedAsset` to generate bindings, much like `freezed`.
- **Generate Dart and C bindings with `build_runner`.** The Dart part goes beside its source file. Headers and C sources mirror the `lib/` directory structure under `native/`. No extra CLI, `ffigen`, or `libclang` is required.
- **Read bytes without copying.** `EmbeddedFile.bytes` returns a read-only view of the native data. Call `clone()` for a writable copy on the Dart heap.
- **Remove unused assets with `native_toolchain_c`.** The `buildEmbedAssets` and `linkEmbedAssets` hooks strip unused asset symbols during `dart build`.

## Prerequisites

- Dart SDK `^3.13.0` (uses primary constructors and `record_use`).
- A C compiler with C23 `#embed` support.

## Installation

Run this command in the package that declares the assets.

```sh
dart pub add embed_assets hooks dev:build_runner
```

## Usage

1. Declare an embedded file

    Create `assets/hello.txt` in your package. In `lib/src/assets.dart`, declare the file and include the generated part.

    ```dart
    import 'package:embed_assets/embed_assets.dart';

    part 'assets.g.dart';

    @EmbedAsset('assets/hello.txt')
    const file1Txt = _$file1Txt;
    ```

    The default C symbol combines the package name and the full asset path in snake_case. In the `example` package, `assets/hello.txt` becomes `example_assets_hello_txt`. To choose a different name, use `@EmbedAsset('assets/hello.txt', symbol: 'my_hello')`.

2. Generate the bindings

    ```bash
    dart run build_runner build

    # To regenerate automatically as you edit, run this instead.
    dart run build_runner watch
    ```

    By default, `build_runner` generates three files for `lib/src/assets.dart`.

    ```text
    <package_root>/
    ├── lib/src/assets.g.dart
    ├── native/src/assets.h
    └── native/src/assets.c
    ```

3. Configure the build and link hooks

    Set `assetName` in both hooks to the path of the Dart file relative to `lib/`. Replace `example` in the imports below with the package name from your `pubspec.yaml`.

    ```dart
    // hook/build.dart
    import 'package:embed_assets/hooks.dart';
    import 'package:hooks/hooks.dart';

    void main(List<String> args) => build(
      args,
      (input, output) => buildEmbedAssets(
        input: input,
        output: output,
        assetName: 'src/assets.dart',
      ),
    );
    ```

    ```dart
    // hook/link.dart
    import 'package:embed_assets/hooks.dart';
    import 'package:example/src/assets.dart' show embedAssetsRecordUseMapping;
    import 'package:hooks/hooks.dart';

    void main(List<String> args) => link(
      args,
      (input, output) => linkEmbedAssets(
        input: input,
        output: output,
        assetName: 'src/assets.dart',
        recordUseMapping: embedAssetsRecordUseMapping,
      ),
    );
    ```

You can now read the embedded file synchronously.

```dart
import 'package:example/src/assets.dart' show file1Txt;

final size = file1Txt.length;      // Byte count without allocating a view.
final view = file1Txt.bytes;       // Read-only, zero-copy Uint8List view.
final mutable = file1Txt.clone();  // Writable copy on the Dart heap.
```

### Customize native output directories (optional)

To separate headers and C sources, set one or both output directories in your package's `build.yaml`. Both default to `native`. Use POSIX paths relative to the package root without `..` segments.

```yaml
targets:
  $default:
    builders:
      embed_assets:
        options:
          output_header_dir: native/include
          output_source_dir: native/src
```

The [split-directory example](../../example/embed/) declares its assets in `lib/embed.dart`. With the settings above, it generates `native/include/embed.h` and `native/src/embed.c`. Its [build hook](../../example/embed/hook/build.dart) passes these arguments to `buildEmbedAssets`.

```dart
assetName: 'embed.dart',
sources: const ['native/src/embed.c'],
includes: const ['native/include'],
```

Use `sources` for C files and `includes` for header search roots. Each list replaces its own default and accepts multiple package-relative paths. If you change just one directory, override only the corresponding list.

After changing directories, run `dart run build_runner build`. The Dart part stays beside its source. The link hook needs no path configuration.

## Examples

- [Default layout with both files under `native/`](example/)
- [Separate header and C source directories](../../example/embed/)

## Development

Coding agents should keep the English and Chinese READMEs in sync.
