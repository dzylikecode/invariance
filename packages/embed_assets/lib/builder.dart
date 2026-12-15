import 'dart:async';
import 'dart:io';

import 'package:build/build.dart';
import 'package:path/path.dart' as p;

import 'src/generator.dart';

/// Creates the `build_runner` builder for `@EmbedAsset` declarations.
///
/// Set `output_header_dir` and `output_source_dir` to override the package-relative
/// native output directories. The Dart part always stays beside its source.
Builder embedAssetsBuilder(BuilderOptions options) {
  final config = options.config;
  return _EmbedAssetsBuilder(
    _directory(config, 'output_header_dir', 'include'),
    _directory(config, 'output_source_dir', 'src'),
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
      libraryName: libraryName,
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

String _directory(Map<String, dynamic> config, String option, String fallback) {
  if (!config.containsKey(option)) return fallback;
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
