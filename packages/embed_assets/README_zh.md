# embed_assets

[English](README.md) | [中文](README_zh.md)

基于 C23 `#embed` 与 `build_runner` 的 Dart 可裁剪文件资产生成器。

## 特性

- **单注解声明**：使用 `@EmbedAsset` 标注 `const` 顶层变量或 `static const` 字段，写法类似 `freezed`。
- **`build_runner` 一对三生成**：每个包含 `@EmbedAsset` 的 `lib/<name>.dart` 默认产出 `lib/<name>.g.dart`、`include/<name>.h` 和 `src/<name>.c`，无需额外 CLI、`ffigen` 或 `libclang`。
- **默认零拷贝**：`EmbeddedFile.bytes` 返回由原生库只读数据段直接支撑的不可变视图；需要可写缓冲区时显式调用 `clone()`。
- **配合 `native_toolchain_c` 自动裁剪**：内置 `buildEmbedAssets` 和 `linkEmbedAssets` hook 辅助函数，在 `dart build` 时自动裁剪未引用的资产符号。

## 环境要求

- Dart SDK `^3.13.0`（使用了 primary constructor 与 `record_use`）。
- 支持 C23 `#embed` 的 C 编译器。示例已在 Apple Clang 21 上通过验证。

## 安装

在声明资源的包中添加以下依赖，然后运行 `dart pub get`。

```yaml
dependencies:
  embed_assets: ^0.2.0
  hooks: ^2.2.0

dev_dependencies:
  build_runner: ^2.16.1
```

**从 0.1.0 升级**时，先用旧版的 `dart run embed_assets clean` 清理生成文件。如果已经升级，只需移除 `include/` 下旧版生成的头文件和 `src/embedded/` 下旧版生成的 C 文件。将脚本中的生成命令改为 `dart run build_runner build`，已有的 `@EmbedAsset` 声明可以保留。

## 使用方式

### 1. 声明嵌入文件

在源文件里引入 `package:embed_assets/embed_assets.dart` 并声明 `part '<file>.g.dart';`：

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

同步读取嵌入字节：

```dart
final size = RawAssets.model.length;        // 获取字节长度，不创建视图对象
final view = RawAssets.model.bytes;         // 零拷贝只读 Uint8List 视图
final mutable = RawAssets.model.clone();    // 显式分配 Dart 堆上的可写副本
```

### 2. 运行 `build_runner`

```bash
dart run build_runner build
dart run build_runner watch
```

`lib/assets.dart` 默认生成以下文件。

```text
<package_root>/
├── include/assets.h
├── src/assets.c
└── lib/assets.g.dart
```

### 3. 配置 Hooks（`native_toolchain_c`）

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

`assetName` 填写 Dart 库相对于 `lib/` 的路径。两个 hook 的 `libraryName` 默认都是 `<packageName>_assets`。如果多个库都声明了资源，请为每个库分别调用两个辅助函数，为不同库指定不同的 `libraryName`，并在链接时传入各自的 `embedAssetsRecordUseMapping`。

### 4. 自定义原生文件输出目录（可选）

在使用 `embed_assets` 的包根目录下编辑 `build.yaml`。头文件目录默认为 `include`，C 源文件目录默认为 `src`，两者可以单独设置。路径相对于包根目录，使用 POSIX 分隔符 `/`，不能包含 `..` 路径段。

```yaml
targets:
  $default:
    builders:
      embed_assets:
        options:
          output_header_dir: native/include
          output_source_dir: native/src
```

两个 hook 不读取 `build.yaml`。它们根据 `assetName` 推导默认的 C 文件和头文件搜索目录。例如，`assets.dart` 对应 `src/assets.c` 和 `include`，`models/assets.dart` 对应 `src/models/assets.c` 和 `include/models`。要使用上面的自定义目录，请在调用 `buildEmbedAssets` 和 `linkEmbedAssets` 时都加上以下参数。

```dart
sources: const ['native/src/assets.c'],
includes: const ['native/include'],
```

两个辅助函数将这两个可选的 `List<String>` 参数传给 `CLibrary`。每个列表都会替换对应的默认值。`sources` 包含生成的 C 文件和需要一同编译的其他 C 文件，`includes` 列出头文件所在的目录。所有路径都相对于包根目录。[示例](../../example/embed/hook/paths.dart) 中的两个 hook 共用这两份列表。

修改目录后，重新运行 `dart run build_runner build`。生成器保留 `lib/` 下的子目录结构。例如，`lib/models/assets.dart` 对应的参数是 `sources: const ['native/src/models/assets.c']` 和 `includes: const ['native/include/models']`，后者指向 `assets.h` 所在的目录。Dart 分部文件仍位于 `lib/models/assets.g.dart`。

## 示例

- [嵌入资源文件](../../example/embed/)

## 开发

针对智能体：

- 记得同步更新中英文 README。
