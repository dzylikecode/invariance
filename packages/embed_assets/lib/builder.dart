import 'dart:async';
import 'dart:io';

import 'package:build/build.dart';
import 'package:path/path.dart' as p;

import 'src/generator.dart';

/// Creates the `build_runner` builder for `@EmbedAsset` declarations.
Builder embedAssetsBuilder(BuilderOptions options) => const _EmbedAssetsBuilder();

final class const _EmbedAssetsBuilder() implements Builder {
  @override
  Map<String, List<String>> get buildExtensions => const {
    'lib/{{}}.dart': [
      'lib/{{}}.g.dart',
      'include/{{}}.h',
      'src/{{}}.c',
    ],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final inputId = buildStep.inputId;
    if (!inputId.path.startsWith('lib/') || inputId.path.endsWith('.g.dart')) {
      return;
    }

    final source = await buildStep.readAsString(inputId);
    if (!source.contains('@EmbedAsset')) return;

    final subpath = inputId.path.substring(
      'lib/'.length,
      inputId.path.length - '.dart'.length,
    );
    final libraryName = '${inputId.package}_assets';
    final packageRoot = Directory.current;

    final declarations = parseDeclarations(
      source: source,
      sourceFile: inputId.path,
      libraryName: libraryName,
      packageRoot: packageRoot,
    );
    if (declarations.isEmpty) return;

    final partId = AssetId(inputId.package, 'lib/$subpath.g.dart');
    final headerId = AssetId(inputId.package, 'include/$subpath.h');
    final cSourceId = AssetId(inputId.package, 'src/$subpath.c');
    final assetId = 'package:${inputId.package}/$subpath.dart';

    await buildStep.writeAsString(
      partId,
      renderDartPart(
        sourceFile: inputId.path,
        assetId: assetId,
        declarations: declarations,
      ),
    );
    await buildStep.writeAsString(
      headerId,
      renderHeader(
        libraryName: libraryName,
        declarations: declarations,
      ),
    );
    await buildStep.writeAsString(
      cSourceId,
      renderCSource(
        headerInclude: p.posix.basename(headerId.path),
        cSourcePath: cSourceId.path,
        declarations: declarations,
      ),
    );
  }
}
