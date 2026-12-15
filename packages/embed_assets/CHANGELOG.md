## 0.1.0

- **feature**: add `@EmbedAsset` annotation and `EmbeddedFile` with zero-copy read-only `bytes` (`asUnmodifiableView`), `length`, and mutable `clone()`.
- **feature**: add `embed_assets` CLI (`generate` with `--check`, `watch` with debounce, and `clean`) generating `include/<lib>.h`, per-asset C23 `#embed` units under `src/embedded/`, and unified `.g.dart` part files containing FFI bindings and `embedAssetsRecordUseMapping`.
- **feature**: add `buildEmbedAssets` and `linkEmbedAssets` hook helpers powered by `native_toolchain_c` with automatic `<packageName>_assets` library naming and `record_use` tree-shaking.

---

- **功能**：新增 `@EmbedAsset` 注解与 `EmbeddedFile`，提供零拷贝只读 `bytes`（`asUnmodifiableView`）、`length` 以及分配可写副本的 `clone()`。
- **功能**：新增 `embed_assets` 命令行工具（支持 `generate`、`--check`、防抖 `watch` 与 `clean`），自动生成 `include/<lib>.h`、`src/embedded/` 下的独立 C23 `#embed` 编译单元，以及包含 FFI 绑定与 `embedAssetsRecordUseMapping` 的三合一 `.g.dart` 分部文件。
- **功能**：基于 `native_toolchain_c` 提供 `buildEmbedAssets` 和 `linkEmbedAssets` hook 辅助函数，默认按 `<packageName>_assets` 推导库名并支持 `record_use` 符号裁剪。
