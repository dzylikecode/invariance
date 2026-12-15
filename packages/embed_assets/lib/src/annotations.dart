import 'package:meta/meta_meta.dart';

/// Marks a `const` top-level variable or `static const` field to be populated
/// with a generated [EmbeddedFile] backed by a C23 `#embed` native symbol.
@Target({TargetKind.topLevelVariable, TargetKind.field})
final class EmbedAsset {
  const EmbedAsset(this.path, {this.symbol});

  /// POSIX path relative to the package root (for example `'assets/model.onnx'`).
  final String path;

  /// Optional native C symbol override.
  ///
  /// When omitted, the generator derives `<library>_<normalized_path>`.
  final String? symbol;
}
