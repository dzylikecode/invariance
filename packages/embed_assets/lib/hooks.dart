import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';
import 'package:record_use/record_use.dart';

/// Builds the C23 `#embed` units under `src/embedded/` for a package using
/// `native_toolchain_c` and registers build dependencies for incremental rebuilds.
Future<void> buildEmbedAssets({
  required BuildInput input,
  required BuildOutputBuilder output,
  required String assetName,
  String? libraryName,
  String std = 'c23',
}) async {
  if (!input.config.buildCodeAssets) return;

  final sources = _relativeSources(input.packageRoot, 'src/embedded');
  if (sources.isEmpty) return;

  final resolvedLibrary = libraryName ?? '${input.packageName}_assets';
  final library = CLibrary(
    name: resolvedLibrary,
    assetName: assetName,
    sources: sources,
    includes: const ['include'],
    std: std,
  );
  await library.build(input: input, output: output);

  output.dependencies.addAll([
    input.packageRoot.resolve('include/$resolvedLibrary.h'),
    ..._filesIn(input.packageRoot.resolve('src/embedded/')),
    ..._filesIn(input.packageRoot.resolve('assets/')),
  ]);
}

/// Links the built C23 `#embed` library while tree-shaking unused asset symbols
/// reported via `record_use`.
Future<void> linkEmbedAssets({
  required LinkInput input,
  required LinkOutputBuilder output,
  required String assetName,
  required Map<String, String> recordUseMapping,
  String? libraryName,
  String std = 'c23',
}) async {
  final targetAssetId = 'package:${input.packageName}/$assetName';
  if (!input.assets.code.any((asset) => asset.id == targetAssetId)) return;

  final sources = _relativeSources(input.packageRoot, 'src/embedded');
  if (sources.isEmpty) return;

  final recorded = input.recordedUses?.calls.keys
      .whereType<Method>()
      .where((method) => method.library.uri == targetAssetId)
      .map((method) => recordUseMapping[method.name])
      .whereType<String>();

  final resolvedLibrary = libraryName ?? '${input.packageName}_assets';
  final library = CLibrary(
    name: resolvedLibrary,
    assetName: assetName,
    sources: sources,
    includes: const ['include'],
    std: std,
  );
  await library.link(
    input: input,
    output: output,
    linkerOptions: LinkerOptions.treeshake(
      symbolsToKeep: recorded ?? recordUseMapping.values,
    ),
  );
}

List<String> _relativeSources(Uri packageRoot, String subDir) {
  final rootDir = Directory.fromUri(packageRoot);
  final targetDir = Directory.fromUri(packageRoot.resolve('$subDir/'));
  if (!targetDir.existsSync()) return const [];
  final prefix = rootDir.path.endsWith(Platform.pathSeparator)
      ? rootDir.path
      : '${rootDir.path}${Platform.pathSeparator}';
  final paths = targetDir
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.c'))
      .map((file) {
        final raw = file.path.startsWith(prefix)
            ? file.path.substring(prefix.length)
            : file.path;
        return raw.replaceAll('\\', '/');
      })
      .toList()
    ..sort();
  return paths;
}

Iterable<Uri> _filesIn(Uri directory) {
  final dir = Directory.fromUri(directory);
  if (!dir.existsSync()) return const [];
  return dir.listSync(recursive: true).whereType<File>().map((f) => f.uri);
}
