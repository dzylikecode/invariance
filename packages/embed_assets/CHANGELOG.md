## Unreleased

- **change** — Default C symbols now use `<package>_<normalized_path>`. For example, `example_assets_assets_hello_txt` becomes `example_assets_hello_txt`. Explicit `symbol` values and library names stay the same.

---

- **变更** — 默认 C 函数名由包名和规范化后的资源路径直接拼接，去掉中间额外的 `_assets`。例如，`example_assets_assets_hello_txt` 变为 `example_assets_hello_txt`。显式指定的 `symbol` 和动态库名保持不变。

## 0.3.0

- **breaking** — Generated headers and C source files now mirror the `lib/` directory structure under `native/` by default. For example, `lib/src/assets.dart` generates `native/src/assets.h` and `native/src/assets.c`.

---

- **变更** — 头文件和 C 源文件默认生成到 `native/` 下，目录结构与 `lib/` 一致。例如，`lib/src/assets.dart` 对应 `native/src/assets.h` 和 `native/src/assets.c`。

## 0.2.1

- **fix**: On Linux and Android, the linker can now discard unused asset functions and their embedded bytes even when several assets share one C source file.

---

- **修复**：在 Linux 和 Android 上，即使多个资源共用一个 C 源文件，链接器也能裁剪未使用的资源函数及其嵌入数据。

## 0.2.0

- **breaking**: Replace the standalone `embed_assets` CLI with `build_runner`. Add `build_runner` to your dev dependencies, then run `dart run build_runner build` or `dart run build_runner watch`.
- **breaking**: Generate one header and one C source per annotated Dart library. For `lib/assets.dart`, the builder writes `lib/assets.g.dart`, `include/assets.h`, and `src/assets.c`. Set `std` only on `buildEmbedAssets`. The link helper now consumes compiled assets directly.
- **feature**: Customize header and C source directories with `output_header_dir` and `output_source_dir`. `buildEmbedAssets` accepts `sources` and `includes` for multiple C files and header search roots.

---

- **破坏性变更**：移除独立的 `embed_assets` 命令行工具。将 `build_runner` 加入开发依赖，使用 `dart run build_runner build` 生成文件，或用 `dart run build_runner watch` 监听改动。
- **破坏性变更**：每个含注解的 Dart 库生成一份头文件和一份 C 源文件。例如，`lib/assets.dart` 对应 `lib/assets.g.dart`、`include/assets.h` 和 `src/assets.c`。仅在 `buildEmbedAssets` 中设置 `std`，`linkEmbedAssets` 直接使用编译产物。
- **功能**：通过 `output_header_dir` 和 `output_source_dir` 自定义头文件和 C 源文件目录。`buildEmbedAssets` 可通过 `sources` 和 `includes` 指定多个 C 文件和头文件搜索根目录。

## 0.1.0

- **feature**: add `@EmbedAsset` annotation and `EmbeddedFile` with zero-copy read-only `bytes` (`asUnmodifiableView`), `length`, and mutable `clone()`.
- **feature**: add `embed_assets` CLI (`generate` with `--check`, `watch` with debounce, and `clean`) generating `include/<lib>.h`, per-asset C23 `#embed` units under `src/embedded/`, and unified `.g.dart` part files containing FFI bindings and `embedAssetsRecordUseMapping`.
- **feature**: add `buildEmbedAssets` and `linkEmbedAssets` hook helpers powered by `native_toolchain_c` with automatic `<packageName>_assets` library naming and `record_use` tree-shaking.

---

- **功能**：新增 `@EmbedAsset` 注解与 `EmbeddedFile`，提供零拷贝只读 `bytes`（`asUnmodifiableView`）、`length` 以及分配可写副本的 `clone()`。
- **功能**：新增 `embed_assets` 命令行工具（支持 `generate`、`--check`、防抖 `watch` 与 `clean`），自动生成 `include/<lib>.h`、`src/embedded/` 下的独立 C23 `#embed` 编译单元，以及包含 FFI 绑定与 `embedAssetsRecordUseMapping` 的三合一 `.g.dart` 分部文件。
- **功能**：基于 `native_toolchain_c` 提供 `buildEmbedAssets` 和 `linkEmbedAssets` hook 辅助函数，默认按 `<packageName>_assets` 推导库名并支持 `record_use` 符号裁剪。
