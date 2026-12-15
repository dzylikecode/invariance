import 'package:build/build.dart';
import 'package:embed_assets/builder.dart';
import 'package:embed_assets/src/generator.dart';
import 'package:test/test.dart';

void main() {
  List<String> outputs(
    Map<String, dynamic> config, {
    String path = 'lib/models/assets.dart',
  }) {
    final builder = embedAssetsBuilder(BuilderOptions(config));
    final input = AssetId('demo', path);
    return expectedOutputs(builder, input).map((id) => id.path).toList();
  }

  group('Native output directories', () {
    test('mirrors the path below lib in a single native directory', () {
      expect(outputs({}, path: 'lib/assets.dart'), [
        'lib/assets.g.dart',
        'native/assets.h',
        'native/assets.c',
      ]);
      expect(outputs({}, path: 'lib/src/assets.dart'), [
        'lib/src/assets.g.dart',
        'native/src/assets.h',
        'native/src/assets.c',
      ]);
    });

    test('allows either directory to be set independently', () {
      expect(outputs({'output_header_dir': 'native/headers/'}), [
        'lib/models/assets.g.dart',
        'native/headers/models/assets.h',
        'native/models/assets.c',
      ]);
      expect(outputs({'output_source_dir': './c/generated'}), [
        'lib/models/assets.g.dart',
        'native/models/assets.h',
        'c/generated/models/assets.c',
      ]);
    });

    test('resolves nested includes and embeds from different roots', () {
      final paths = outputs({
        'output_header_dir': 'native/include',
        'output_source_dir': 'native/src',
      });
      expect(paths, [
        'lib/models/assets.g.dart',
        'native/include/models/assets.h',
        'native/src/models/assets.c',
      ]);
      final source = renderCSource(
        headerInclude: 'models/assets.h',
        cSourcePath: paths.last,
        declarations: const [
          EmbedDeclaration(
            sourceFile: 'lib/models/assets.dart',
            memberName: 'model',
            assetPath: 'assets/model.bin',
            symbol: 'demo_model',
          ),
        ],
      );
      expect(source, contains('#include "models/assets.h"'));
      expect(source, contains('#embed "../../../assets/model.bin"'));
    });

    test('rejects invalid directories before creating any outputs', () {
      for (final option in ['output_header_dir', 'output_source_dir']) {
        for (final invalid in [
          null,
          42,
          '',
          '  ',
          '/tmp',
          '../out',
          'a/../b',
          'C:/files',
          r'c\src',
          'out/{{}}',
        ]) {
          expect(
            () => outputs({option: invalid}),
            throwsA(isA<ArgumentError>().having((e) => e.name, 'name', option)),
            reason: '$option = $invalid',
          );
        }
      }
    });
  });
}
