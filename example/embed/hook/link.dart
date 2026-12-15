import 'package:embed/embed.dart' show embedAssetsRecordUseMapping;
import 'package:embed_assets/hooks.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) => link(
  args,
  (input, output) => linkEmbedAssets(
    input: input,
    output: output,
    libraryName: 'embed_assets',
    assetName: 'embed.dart',
    recordUseMapping: embedAssetsRecordUseMapping,
  ),
);
