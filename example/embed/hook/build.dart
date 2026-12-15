import 'package:embed_assets/hooks.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) => build(
  args,
  (input, output) => buildEmbedAssets(
    input: input,
    output: output,
    libraryName: 'embed_assets',
    assetName: 'src/native/embed_assets.g.dart',
  ),
);
