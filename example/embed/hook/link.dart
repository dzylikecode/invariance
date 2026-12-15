import 'package:embed/embed.dart' show embedAssetsRecordUseMapping;
import 'package:embed_assets/hooks.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) => link(
  args,
  (input, output) => linkEmbedAssets(
    input: input,
    output: output,
    assetName: 'embed.dart',
    recordUseMapping: embedAssetsRecordUseMapping,
  ),
);
