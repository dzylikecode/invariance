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
/// defaults are `['src/models/assets.c']` and `['include/models']`.
Future<void> buildEmbedAssets({
  required BuildInput input,
  required BuildOutputBuilder output,
  required String assetName,
  List<String>? sources,
  List<String>? includes,
  String? libraryName,
  String std = 'c23',
}) async {
  if (!input.config.buildCodeAssets) return;

  final library = _nativeLibrary(
    input,
    assetName: assetName,
    sources: sources,
    includes: includes,
    libraryName: libraryName,
    std: std,
  );
  if (library == null) return;

  await library.build(input: input, output: output);

  // CLibrary tracks sources and files in include directories. The C23
  // #embed inputs are additional dependencies of the build hook.
  output.dependencies.addAll(_filesIn(input.packageRoot.resolve('assets/')));
}

/// Links the built C23 `#embed` library while tree-shaking unused asset symbols
/// reported via `record_use`.
///
/// Pass the same [sources] and [includes] as [buildEmbedAssets].
Future<void> linkEmbedAssets({
  required LinkInput input,
  required LinkOutputBuilder output,
  required String assetName,
  required Map<String, String> recordUseMapping,
  List<String>? sources,
  List<String>? includes,
  String? libraryName,
  String std = 'c23',
}) async {
  final targetAssetId = 'package:${input.packageName}/$assetName';
  if (!input.assets.code.any((asset) => asset.id == targetAssetId)) return;

  final library = _nativeLibrary(
    input,
    assetName: assetName,
    sources: sources,
    includes: includes,
    libraryName: libraryName,
    std: std,
  );
  if (library == null) return;

  final recorded = input.recordedUses?.calls.keys
      .whereType<Method>()
      .where((method) => method.library.uri == targetAssetId)
      .map((method) => recordUseMapping[method.name])
      .whereType<String>();

  await library.link(
    input: input,
    output: output,
    linkerOptions: LinkerOptions.treeshake(
      symbolsToKeep: recorded ?? recordUseMapping.values,
    ),
  );
}

CLibrary? _nativeLibrary(
  HookInput input, {
  required String assetName,
  required List<String>? sources,
  required List<String>? includes,
  required String? libraryName,
  required String std,
}) {
  final stem = assetName.endsWith('.dart')
      ? p.posix.withoutExtension(assetName)
      : assetName;
  if (sources == null) {
    final generated = 'src/$stem.c';
    // The default source may not exist before the first build_runner build.
    if (!File.fromUri(input.packageRoot.resolveUri(Uri.file(generated)))
        .existsSync()) {
      return null;
    }
    sources = [generated];
  }
  return CLibrary(
    name: libraryName ?? '${input.packageName}_assets',
    assetName: assetName,
    sources: sources,
    includes: includes ?? [p.posix.dirname('include/$stem.h')],
    std: std,
  );
}

Iterable<Uri> _filesIn(Uri directory) {
  final dir = Directory.fromUri(directory);
  if (!dir.existsSync()) return const [];
  return dir.listSync(recursive: true).whereType<File>().map((f) => f.uri);
}
