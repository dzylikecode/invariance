import 'package:embed_assets/hooks.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) => build(
  args,
  (input, output) => buildEmbedAssets(
    input: input,
    output: output,
    assetName: 'embed.dart',
    sources: const ['native/src/embed.c'],
    includes: const ['native/include'],
  ),
);
