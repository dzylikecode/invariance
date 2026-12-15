import 'package:embed/src/native/embed_assets.record_use_mapping.g.dart';
import 'package:embed_assets/hooks.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) => link(
  args,
  (input, output) => linkEmbedAssets(
    input: input,
    output: output,
    libraryName: 'embed_assets',
    assetName: 'src/native/embed_assets.g.dart',
    recordUseMapping: recordUseMapping,
  ),
);
