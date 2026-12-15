# embed_assets

[English](README.md) | [中文](README_zh.md)

基于 C23 `#embed` 的 Dart 可裁剪文件资产与代码生成器。

## 特性

- **单注解声明**：使用 `@EmbedAsset` 标注 `const` 顶层变量或 `static const` 字段，写法类似 `freezed`。
- **三合一分部文件**：直接生成单个 `.g.dart` 分部文件，内置 `@Native` + `@RecordUse()` 绑定、`EmbedAssetSlice`、`embedAssetsRecordUseMapping` 和 `_$<name>` 常量，无需额外运行 `ffigen` 或安装 `libclang`。
- **按资产拆分 C23 `#embed` 单元**：每个资产独立生成 `src/embedded/<symbol>.c`，修改单个资产时只重编对应编译单元。
- **默认零拷贝**：`EmbeddedFile.bytes` 返回由原生库只读数据段直接支撑的不可变视图；需要可写缓冲区时显式调用 `clone()`。
- **配合 `native_toolchain_c` 自动裁剪**：内置 `buildEmbedAssets` 和 `linkEmbedAssets` hook 辅助函数，在 `dart build` 时自动裁剪未引用的资产符号。

## 环境要求

- Dart SDK `^3.13.0`（使用了 primary constructor 与 `record_use`）。
- 支持 C23 `#embed` 的 C 编译器（Clang 19+、GCC 15+ 或 MSVC 19.44+）。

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

### 2. 运行生成器

```bash
dart run embed_assets generate
dart run embed_assets generate --check
dart run embed_assets watch
dart run embed_assets clean
```

参数说明：

- `--root <dir>`：指定目标包根目录（默认为当前工作目录）。
- `--check`：搭配 `generate` 使用，仅检查生成文件是否最新，不写入磁盘（存在漂移时返回非零退出码）。
- `--debounce <dur>`：搭配 `watch` 使用，声明编辑事件的防抖窗口（默认 `200ms`）。

生成目录结构：

```text
<package_root>/
├── include/<pkg>_assets.h
├── src/embedded/<symbol>.c
└── lib/<source>.g.dart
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

生成器与 hook 默认都会将 `libraryName` 推导为 `<packageName>_assets`，必要时可显式传入覆盖。

## 示例

- [嵌入资源文件](../../example/embed/)

## 开发

针对智能体：

- 记得同步更新中英文 README。
