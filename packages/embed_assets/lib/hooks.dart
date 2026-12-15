import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';
import 'package:record_use/record_use.dart';

/// Builds the generated C23 `#embed` source file (`src/<stem>.c`) using
/// `native_toolchain_c` and registers build dependencies for incremental rebuilds.
Future<void> buildEmbedAssets({
  required BuildInput input,
  required BuildOutputBuilder output,
  required String assetName,
  String? libraryName,
  String std = 'c23',
}) async {
  if (!input.config.buildCodeAssets) return;

  final stem = _stripDartExtension(assetName);
  final cRel = 'src/$stem.c';
  final hRel = 'include/$stem.h';
  if (!File.fromUri(input.packageRoot.resolve(cRel)).existsSync()) return;

  final includeDir = _dirname(hRel);
  final resolvedLibrary = libraryName ?? '${input.packageName}_assets';
  final library = CLibrary(
    name: resolvedLibrary,
    assetName: assetName,
    sources: [cRel],
    includes: [includeDir],
    std: std,
  );
  await library.build(input: input, output: output);

  output.dependencies.addAll([
    input.packageRoot.resolve(hRel),
    input.packageRoot.resolve(cRel),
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

  final stem = _stripDartExtension(assetName);
  final cRel = 'src/$stem.c';
  final hRel = 'include/$stem.h';
  if (!File.fromUri(input.packageRoot.resolve(cRel)).existsSync()) return;

  final recorded = input.recordedUses?.calls.keys
      .whereType<Method>()
      .where((method) => method.library.uri == targetAssetId)
      .map((method) => recordUseMapping[method.name])
      .whereType<String>();

  final resolvedLibrary = libraryName ?? '${input.packageName}_assets';
  final library = CLibrary(
    name: resolvedLibrary,
    assetName: assetName,
    sources: [cRel],
    includes: [_dirname(hRel)],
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

String _stripDartExtension(String path) =>
    path.endsWith('.dart') ? path.substring(0, path.length - '.dart'.length) : path;

String _dirname(String posixPath) {
  final index = posixPath.lastIndexOf('/');
  return index == -1 ? '.' : posixPath.substring(0, index);
}

Iterable<Uri> _filesIn(Uri directory) {
  final dir = Directory.fromUri(directory);
  if (!dir.existsSync()) return const [];
  return dir.listSync(recursive: true).whereType<File>().map((f) => f.uri);
}
