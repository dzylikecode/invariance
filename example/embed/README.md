# 用 C23 `#embed` 嵌入资源

本例使用 [`embed_assets`](../../packages/embed_assets/README_zh.md) 0.2.0 将两个文本文件编译进原生库。程序通过 Dart 常量访问文件，运行时无需读取 `assets/` 目录。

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

本例在 [`build.yaml`](build.yaml) 中将头文件和 C 源文件从默认的 `include/` 和 `src/` 移到 `native/` 下。

```yaml
targets:
  $default:
    builders:
      embed_assets:
        options:
          output_header_dir: native/include
          output_source_dir: native/src
```

两个 hook 不读取 `build.yaml`。本例在 [`hook/paths.dart`](hook/paths.dart) 中定义了两份列表，分别传给 `buildEmbedAssets` 和 `linkEmbedAssets` 的同名参数。

```dart
const sources = ['native/src/embed.c'];
const includes = ['native/include'];
```

`sources` 可以加入其他要编译的 C 文件，`includes` 可以列出多个头文件搜索目录。修改输出目录时，请同步更新 `build.yaml` 和 `hook/paths.dart`，再运行 `dart run build_runner build`。输出目录使用相对于包根目录的 POSIX 路径，不能包含 `..` 路径段。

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
