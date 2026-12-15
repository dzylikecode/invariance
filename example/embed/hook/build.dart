import 'package:embed_assets/hooks.dart';
import 'package:hooks/hooks.dart';

import 'paths.dart' as paths;

void main(List<String> args) => build(
  args,
  (input, output) => buildEmbedAssets(
    input: input,
    output: output,
    assetName: 'embed.dart',
    sources: paths.sources,
    includes: paths.includes,
  ),
);
