# 用 C23 `#embed` 嵌入资源

本例使用 [`embed_assets`](../../packages/embed_assets/README_zh.md) 将两个文本文件编译进原生库。程序通过 Dart 常量访问文件，运行时无需读取 `assets/` 目录。

## 运行示例

需要 Dart SDK `^3.13.0` 和支持 C23 `#embed` 的 C 编译器。在 `example/embed/` 下运行以下命令。

```sh
dart pub get
dart run build_runner build
dart run example/main.dart
```

`main.dart` 会输出 `assets/file1.txt` 的完整 UTF-8 文本。运行 `dart run example/size.dart` 可以查看文件的字节数。

## 声明与读取

[`lib/embed.dart`](lib/embed.dart) 中的 `Assets` 声明了两个资源。每个常量的初始化器都是 `_$` 加上常量名。

```dart
import 'package:embed_assets/embed_assets.dart';

part 'embed.g.dart';

abstract final class Assets {
  @EmbedAsset('assets/file1.txt')
  static const file1Txt = _$file1Txt;

  @EmbedAsset('assets/fold1/file1.txt')
  static const fold1File1Txt = _$fold1File1Txt;
}
```

`Assets.file1Txt.bytes` 返回原生数据的零拷贝只读视图。需要修改内容时，使用 `Assets.file1Txt.clone()` 获取独立的可写副本。`Assets.fold1File1Txt` 对应一个空文件，长度为零。

## 配置输出目录

默认情况下，生成器在 `native/` 下保留 `lib/` 的目录结构。例如，`lib/embed.dart` 对应 `native/embed.h` 和 `native/embed.c`。可以参考[使用默认布局的示例](../../packages/embed_assets/example/)。

本例通过 [`build.yaml`](build.yaml) 将头文件和 C 源文件分开存放。

```yaml
targets:
  $default:
    builders:
      embed_assets:
        options:
          output_header_dir: native/include
          output_source_dir: native/src
```

在 [`hook/build.dart`](hook/build.dart) 的 `buildEmbedAssets` 调用中指定编译输入。

```dart
sources: const ['native/src/embed.c'],
includes: const ['native/include'],
```

修改目录时，同步更新 `build.yaml` 和 `hook/build.dart`，再运行 `dart run build_runner build`。如果只配置一个目录，另一个仍默认为 `native/`。使用默认布局时，可以同时省略这两项配置和对应的编译参数。link hook 无需配置路径。

## 修改资源

修改 `lib/embed.dart` 中的注解后，重新运行 `dart run build_runner build`。开发时也可以用 `dart run build_runner watch` 监听声明变更。生成器会同步更新以下三个文件。

| 生成文件 | 用途 |
| --- | --- |
| `lib/embed.g.dart` | Dart 常量、FFI 绑定和符号映射 |
| `native/include/embed.h` | 结构体和函数声明 |
| `native/src/embed.c` | 两个资源的 `#embed` 定义 |

只替换已有资源的内容时，路径不变，直接重新运行程序或构建应用即可。[`hook/build.dart`](hook/build.dart) 通过 `native_toolchain_c` 编译 C 源码，并追踪资源变化。

## 验证裁剪

[`hook/link.dart`](hook/link.dart) 根据 `record_use` 记录和生成的符号映射保留用到的原生入口。可以分别构建三个示例来观察结果。

```sh
dart build cli --target=example/main.dart --output=build/cli/main
dart build cli --target=example/size.dart --output=build/cli/size
dart build cli --target=example/unused.dart --output=build/cli/unused
```

`main.dart` 和 `size.dart` 都只使用根目录的 `file1.txt`。读取字节和长度共用同一个原生入口，嵌套文件可以被裁剪。`unused.dart` 不读取任何资源，生成的应用无需携带该动态库。

在仓库根目录运行 `dart test test/embed --concurrency=1` 可验证生成、字节读取和链接裁剪。
