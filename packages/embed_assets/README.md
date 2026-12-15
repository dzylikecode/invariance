# embed_assets

Tree-shakeable C23 `#embed` file assets and code generator for Dart.

## Usage

Annotate `const` top-level variables or `static const` fields with `@EmbedAsset`:

```dart
import 'package:embed_assets/embed_assets.dart';

part 'assets.g.dart';

abstract final class RawAssets {
  @EmbedAsset('assets/model.onnx')
  static const model = _$model;

  @EmbedAsset('assets/robot.xml', symbol: 'custom_robot_xml')
  static const robotXml = _$robotXml;
}
```

Run the generator from your package root:

```sh
dart run embed_assets generate
dart run embed_assets generate --check
dart run embed_assets watch
dart run embed_assets clean
```

`EmbeddedFile.bytes` returns a zero-copy unmodifiable `Uint8List` view backed
by the native library's read-only data segment. Call `EmbeddedFile.clone()`
when a mutable Dart-owned buffer is needed.

## Hooks (`native_toolchain_c`)

```dart
// hook/build.dart
import 'package:embed_assets/hooks.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) => build(
  args,
  (input, output) => buildEmbedAssets(
    input: input,
    output: output,
    libraryName: 'my_pkg_assets',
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
    libraryName: 'my_pkg_assets',
    assetName: 'assets.dart',
    recordUseMapping: embedAssetsRecordUseMapping,
  ),
);
```
