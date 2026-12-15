import 'package:meta/meta_meta.dart';

/// Marks a `const` top-level variable or `static const` field to be populated
/// with a generated [EmbeddedFile] backed by a C23 `#embed` native symbol.
@Target({TargetKind.topLevelVariable, TargetKind.field})
final class const EmbedAsset(
  /// POSIX path relative to the package root (for example `'assets/model.onnx'`).
  final String path, {

  /// Optional native C symbol override.
  ///
  /// Defaults to `<package>_<normalized_path>`, including the file extension.
  /// In package `example`, `assets/hello.txt` becomes `example_assets_hello_txt`.
  final String? symbol,
});
