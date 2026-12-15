import 'package:embed_assets/embed_assets.dart';

import 'src/native/embed_assets.g.dart';

export 'package:embed_assets/embed_assets.dart' show EmbeddedFile;

part 'embed.g.dart';

/// Resources embedded in the native library via C23 `#embed`.
abstract final class Assets {
  /// The resource at `assets/file1.txt`.
  @EmbedAsset('assets/file1.txt')
  static const file1Txt = _$file1Txt;

  /// The resource at `assets/fold1/file1.txt`.
  @EmbedAsset('assets/fold1/file1.txt')
  static const fold1File1Txt = _$fold1File1Txt;
}
