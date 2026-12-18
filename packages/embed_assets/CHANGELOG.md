## unrelease

- **change**: Default C function names now combine the package name and the normalized asset path without the extra `_assets` between them.
- **change**: In C mode, `XXX_EXTERN_C` now expands to nothing instead of `extern`.

---

- **变更**：默认 C 函数名由包名和规范化后的资源路径直接拼接，去掉中间额外的 `_assets`。
- **变更**：在 C 模式下，`XXX_EXTERN_C` 宏的定义从 `extern` 改为空。

## 0.3.0

- **change**: Headers and C source files are now generated under `native/` by default, mirroring the directory structure of `lib/`. For example, `lib/src/assets.dart` generates `native/src/assets.h` and `native/src/assets.c`.

---

- **变更**：头文件和 C 源文件默认生成到 `native/` 下，目录结构与 `lib/` 一致。例如，`lib/src/assets.dart` 对应 `native/src/assets.h` 和 `native/src/assets.c`。

## 0.2.1

- **fix**: On Linux and Android, the linker can now discard unused asset functions and their embedded bytes even when several assets share one C source file.

---

- **修复**：在 Linux 和 Android 上，即使多个资源共用一个 C 源文件，链接器也能裁剪未使用的资源函数及其嵌入数据。

## 0.2.0

- **breaking**: Remove the standalone `embed_assets` CLI. Add `build_runner` to your dev dependencies, then run `dart run build_runner build` to generate files or `dart run build_runner watch` to watch for changes.
- **breaking**: Generate one header and one C source file per annotated Dart library. For example, `lib/assets.dart` generates `lib/assets.g.dart`, `include/assets.h`, and `src/assets.c`. Set `std` only in `buildEmbedAssets`. `linkEmbedAssets` now uses the compiled assets directly.
- **feature**: Customize the header and C source directories with `output_header_dir` and `output_source_dir`. In `buildEmbedAssets`, use `sources` to specify multiple C files and `includes` to specify header search directories.

---

- **破坏性变更**：移除独立的 `embed_assets` 命令行工具。将 `build_runner` 加入开发依赖，使用 `dart run build_runner build` 生成文件，或用 `dart run build_runner watch` 监听改动。
- **破坏性变更**：每个含注解的 Dart 库生成一份头文件和一份 C 源文件。例如，`lib/assets.dart` 对应 `lib/assets.g.dart`、`include/assets.h` 和 `src/assets.c`。仅在 `buildEmbedAssets` 中设置 `std`，`linkEmbedAssets` 直接使用编译产物。
- **功能**：通过 `output_header_dir` 和 `output_source_dir` 自定义头文件和 C 源文件目录。`buildEmbedAssets` 可通过 `sources` 和 `includes` 指定多个 C 文件和头文件搜索根目录。

## 0.1.0

- **feature**: Add the `@EmbedAsset` annotation and `EmbeddedFile`, which exposes a zero-copy, read-only `bytes` view via `asUnmodifiableView` and a `length` getter. `clone()` allocates a writable copy.
- **feature**: Add the `embed_assets` CLI with `generate` (including `--check`), debounced `watch`, and `clean`. It generates `include/<lib>.h`, a C23 `#embed` translation unit per asset under `src/embedded/`, and a combined `.g.dart` part file containing FFI bindings and `embedAssetsRecordUseMapping`.
- **feature**: Add the `buildEmbedAssets` and `linkEmbedAssets` hook helpers based on `native_toolchain_c`. They derive the default library name as `<packageName>_assets` and support symbol tree shaking via `record_use`.

---

- **功能**：新增 `@EmbedAsset` 注解与 `EmbeddedFile`，提供零拷贝只读 `bytes`（`asUnmodifiableView`）、`length` 以及分配可写副本的 `clone()`。
- **功能**：新增 `embed_assets` 命令行工具（支持 `generate`、`--check`、防抖 `watch` 与 `clean`），自动生成 `include/<lib>.h`、`src/embedded/` 下的独立 C23 `#embed` 编译单元，以及包含 FFI 绑定与 `embedAssetsRecordUseMapping` 的三合一 `.g.dart` 分部文件。
- **功能**：基于 `native_toolchain_c` 提供 `buildEmbedAssets` 和 `linkEmbedAssets` hook 辅助函数，默认按 `<packageName>_assets` 推导库名并支持 `record_use` 符号裁剪。
