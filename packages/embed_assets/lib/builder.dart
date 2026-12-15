import 'dart:async';
import 'dart:io';

import 'package:build/build.dart';
import 'package:path/path.dart' as p;

import 'src/generator.dart';

/// Creates the `build_runner` builder for `@EmbedAsset` declarations.
///
/// Headers and C sources mirror the paths under `lib/` in `native/`. Override
/// either root with `output_header_dir` or `output_source_dir`. The Dart part
/// stays beside its source.
Builder embedAssetsBuilder(BuilderOptions options) {
  final config = options.config;
  return _EmbedAssetsBuilder(
    _directory(config, 'output_header_dir'),
    _directory(config, 'output_source_dir'),
  );
}

final class _EmbedAssetsBuilder(final String headerDir, final String sourceDir)
    implements Builder {
  @override
  Map<String, List<String>> get buildExtensions => {
    'lib/{{}}.dart': [
      'lib/{{}}.g.dart',
      p.posix.join(headerDir, '{{}}.h'),
      p.posix.join(sourceDir, '{{}}.c'),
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

    final libraryName = '${inputId.package}_assets';
    final packageRoot = Directory.current;

    final declarations = parseDeclarations(
      source: source,
      sourceFile: inputId.path,
      packageName: inputId.package,
      packageRoot: packageRoot,
    );
    if (declarations.isEmpty) return;

    final [partId, headerId, cSourceId] = expectedOutputs(
      this,
      inputId,
    ).toList();
    final assetId = inputId.uri.toString();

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
      renderHeader(libraryName: libraryName, declarations: declarations),
    );
    await buildStep.writeAsString(
      cSourceId,
      renderCSource(
        headerInclude: p.posix.relative(headerId.path, from: headerDir),
        cSourcePath: cSourceId.path,
        declarations: declarations,
      ),
    );
  }
}

String _directory(Map<String, dynamic> config, String option) {
  if (!config.containsKey(option)) return 'native';
  final value = config[option];
  if (value is! String ||
      value.trim().isEmpty ||
      p.posix.isAbsolute(value) ||
      value.split('/').contains('..') ||
      RegExp(r'[\\:{}\x00-\x1f]').hasMatch(value)) {
    throw ArgumentError.value(
      value,
      option,
      'Expected a package-relative directory using "/" without ".." segments.',
    );
  }
  final normalized = p.posix.normalize(value);
  return normalized == '.' ? '' : normalized;
}
