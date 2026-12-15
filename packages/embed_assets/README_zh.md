# embed_assets

[English](README.md) | [中文](README_zh.md)

基于 C23 `#embed` 与 `build_runner` 的 Dart 可裁剪文件资产生成器。

## 特性

- **单注解声明**。使用 `@EmbedAsset` 标注 `const` 顶层变量或 `static const` 字段，写法类似 `freezed`。
- **自动生成 Dart 和 C 绑定**。`build_runner` 在声明文件旁生成 Dart 分部文件，在 `native/` 下按 `lib/` 的目录结构生成头文件和 C 源文件，无需额外 CLI、`ffigen` 或 `libclang`。
- **零拷贝读取**。`EmbeddedFile.bytes` 返回原生数据的只读视图。调用 `clone()` 可获取由 Dart 管理的可写副本。
- **配合 `native_toolchain_c` 自动裁剪**。内置 `buildEmbedAssets` 和 `linkEmbedAssets` hook 辅助函数，在 `dart build` 时自动裁剪未引用的资产符号。

## 环境要求

- Dart SDK `^3.13.0`（使用了 primary constructor 与 `record_use`）。
- 支持 C23 `#embed` 的 C 编译器。

## 安装

在声明资源的包中运行以下命令。

```sh
dart pub add embed_assets hooks dev:build_runner
```

## 使用方式

1. 声明嵌入文件

    在 `lib/src/assets.dart` 中声明资源并引入生成的分部文件。

    ```dart
    import 'package:embed_assets/embed_assets.dart';

    part 'assets.g.dart';

    @EmbedAsset('assets/hello.txt')
    const file1Txt = _$file1Txt;
    ```

    默认 C 函数名由包名和转为蛇形命名的完整资源路径组成。例如，`example` 包中的 `assets/hello.txt` 对应 `example_assets_hello_txt`。也可以用 `@EmbedAsset('assets/hello.txt', symbol: 'my_hello')` 指定函数名。

2. 生成代码

    ```bash
    dart run build_runner build
    #如果需要监听
    dart run build_runner watch
    ```

    `lib/src/assets.dart` 默认生成以下三个文件。

    ```text
    <package_root>/
    ├── lib/src/assets.g.dart
    ├── native/src/assets.h
    └── native/src/assets.c
    ```  

3. 配置 hook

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

现在可以同步地读取文件了

```dart
import 'package:example/src/assets.dart' show file1Txt;

final size = file1Txt.length;        // 获取字节长度，不创建视图对象
final view = file1Txt.bytes;         // 零拷贝只读 Uint8List 视图
final mutable = file1Txt.clone();    // 显式分配 Dart 堆上的可写副本
```

### 自定义原生文件输出目录（可选）

要分开存放头文件和 C 源文件，在包根目录的 `build.yaml` 中指定其中一个或两个输出目录。两项默认值都是 `native`。路径相对于包根目录，使用 POSIX 分隔符 `/`，不能包含 `..` 路径段。

```yaml
targets:
  $default:
    builders:
      embed_assets:
        options:
          output_header_dir: native/include
          output_source_dir: native/src
```

[分目录示例](../../example/embed/) 在 `lib/embed.dart` 中声明资源。上述配置会生成 `native/include/embed.h` 和 `native/src/embed.c`。[build hook](../../example/embed/hook/build.dart) 调用 `buildEmbedAssets` 时传入以下参数。

```dart
assetName: 'embed.dart',
sources: const ['native/src/embed.c'],
includes: const ['native/include'],
```

`sources` 指定 C 源文件，`includes` 指定头文件搜索根目录。每个列表都可以指定多个相对于包根目录的路径，传入后会覆盖对应的默认值。只调整一个目录时，传入对应的列表即可。

修改目录后重新运行 `dart run build_runner build`。Dart 分部文件仍与声明文件同级。link hook 无需配置路径。

## 示例

- [默认布局，头文件和 C 源文件都在 `native/` 下](example/)
- [分开存放头文件和 C 源文件](../../example/embed/)

## 开发

针对智能体：

- 记得同步更新中英文 README。
