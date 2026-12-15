import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';
import 'package:path/path.dart' as p;
import 'package:record_use/record_use.dart';

/// Builds the generated C23 source and registers incremental build dependencies.
///
/// [sources] lists C source files and [includes] lists header search directories,
/// relative to the package root. For `assetName: 'models/assets.dart'`, the
/// defaults are `['src/models/assets.c']` and `['include']`.
Future<void> buildEmbedAssets({
  required BuildInput input,
  required BuildOutputBuilder output,
  required String assetName,
  List<String>? sources,
  List<String> includes = const ['include'],
  String? libraryName,
  String std = 'c23',
}) async {
  if (!input.config.buildCodeAssets) return;

  // ELF linkers collect whole sections. Keep each loader and its embedded
  // bytes independently removable even when they share a C source file.
  final target = input.config.code.targetOS;
  final splitSections =
      input.config.linkingEnabled &&
      (target == OS.linux || target == OS.android);
  final library = CLibrary(
    name: libraryName ?? '${input.packageName}_assets',
    assetName: assetName,
    sources: sources ?? ['src/${p.posix.setExtension(assetName, '.c')}'],
    includes: includes,
    flags: splitSections
        ? const ['-ffunction-sections', '-fdata-sections']
        : const [],
    std: std,
  );
  await library.build(input: input, output: output);

  // CLibrary tracks sources and files in include directories. The C23
  // #embed inputs are additional dependencies of the build hook.
  output.dependencies.addAll(_filesIn(input.packageRoot.resolve('assets/')));
}

/// Links the build hook's native asset, keeping the symbols used by Dart.
Future<void> linkEmbedAssets({
  required LinkInput input,
  required LinkOutputBuilder output,
  required String assetName,
  required Map<String, String> recordUseMapping,
  String? libraryName,
}) async {
  final targetAssetId = 'package:${input.packageName}/$assetName';
  if (!input.assets.code.any((asset) => asset.id == targetAssetId)) return;

  final recorded = input.recordedUses?.calls.keys
      .whereType<Method>()
      .where((method) => method.library.uri == targetAssetId)
      .map((method) => recordUseMapping[method.name])
      .whereType<String>();

  final library = CLibrary(
    name: libraryName ?? '${input.packageName}_assets',
    assetName: assetName,
  );
  await library.link(
    input: input,
    output: output,
    linkerOptions: LinkerOptions.treeshake(
      symbolsToKeep: recorded ?? recordUseMapping.values,
    ),
  );
}

Iterable<Uri> _filesIn(Uri directory) {
  final dir = Directory.fromUri(directory);
  if (!dir.existsSync()) return const [];
  return dir.listSync(recursive: true).whereType<File>().map((f) => f.uri);
}
