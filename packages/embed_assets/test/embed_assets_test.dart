import 'dart:ffi';
import 'dart:io';

import 'package:embed_assets/embed_assets.dart';
import 'package:embed_assets/src/generator.dart';
import 'package:ffi/ffi.dart' show calloc;
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('EmbeddedFile', () {
    test('returns zero-copy read-only view and mutable clone', () {
      final buffer = calloc<Uint8>(4);
      addTearDown(() => calloc.free(buffer));
      buffer[0] = 10;
      buffer[1] = 20;
      buffer[2] = 30;
      buffer[3] = 40;

      final file = EmbeddedFile.fromLoader(
        path: 'assets/sample.bin',
        symbol: 'demo_assets_sample_bin',
        loader: () => (data: buffer, size: 4),
      );

      expect(file.path, 'assets/sample.bin');
      expect(file.symbol, 'demo_assets_sample_bin');
      expect(file.length, 4);

      final view = file.bytes;
      expect(view, [10, 20, 30, 40]);
      expect(() => view[0] = 99, throwsUnsupportedError);

      final copy = file.clone();
      copy[0] = 99;
      expect(buffer[0], 10);
      expect(file.bytes[0], 10);
    });

    test('handles zero-length embedded files', () {
      final file = EmbeddedFile.fromLoader(
        path: 'assets/empty.bin',
        symbol: 'demo_assets_empty_bin',
        loader: () => (data: nullptr, size: 0),
      );

      expect(file.length, 0);
      expect(file.bytes, isEmpty);
      expect(file.clone(), isEmpty);
    });
  });

  test('default symbols combine the package and the full asset path', () {
    for (final (path, symbol) in [
      ('assets/hello.txt', 'example_assets_hello_txt'),
      ('models/robotArm.onnx', 'example_models_robot_arm_onnx'),
      ('hello.txt', 'example_hello_txt'),
    ]) {
      expect(
        deriveSymbolName(packageName: 'example', assetPath: path),
        symbol,
      );
    }
  });

  group('parseDeclarations & renderers', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('embed_assets_test_');
      Directory(p.join(tempRoot.path, 'assets')).createSync(recursive: true);
      File(p.join(tempRoot.path, 'assets', 'model.onnx')).writeAsBytesSync([1, 2, 3]);
      File(p.join(tempRoot.path, 'assets', 'robot.xml')).writeAsStringSync('<mujoco/>');
    });

    tearDown(() {
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    test('renders single header, single C23 source, and unified part', () {
      const source = '''
import 'package:embed_assets/embed_assets.dart';

part 'embed.g.dart';

abstract final class RawAssets {
  @EmbedAsset('assets/model.onnx')
  static const model = _\$model;

  @EmbedAsset('assets/robot.xml', symbol: 'custom_robot_xml')
  static const robotXml = _\$robotXml;
}
''';

      final declarations = parseDeclarations(
        source: source,
        sourceFile: 'lib/embed.dart',
        packageName: 'demo_pkg',
        packageRoot: tempRoot,
      );
      expect(declarations.map((declaration) => declaration.symbol), [
        'demo_pkg_assets_model_onnx',
        'custom_robot_xml',
      ]);

      final header = renderHeader(
        libraryName: 'demo_pkg_assets',
        declarations: declarations,
      );
      expect(header, contains('typedef struct EmbedAssetSlice'));
      expect(header, contains('demo_pkg_assets_model_onnx(void);'));
      expect(header, contains('custom_robot_xml(void);'));

      final cSource = renderCSource(
        headerInclude: 'embed.h',
        cSourcePath: 'native/embed.c',
        declarations: declarations,
      );
      expect(cSource, contains('#include "embed.h"'));
      expect(cSource, contains('#embed "../assets/model.onnx"'));
      expect(cSource, contains('#embed "../assets/robot.xml"'));

      final part = renderDartPart(
        sourceFile: 'lib/embed.dart',
        assetId: 'package:demo_pkg/embed.dart',
        declarations: declarations,
      );
      expect(part, contains('const embedAssetsRecordUseMapping'));
      expect(part, contains('const EmbeddedFile _\$model'));
    });

    test('rejects non-const declarations and duplicate symbols', () {
      expect(
        () => parseDeclarations(
          source: '''
class Bad {
  @EmbedAsset('assets/model.onnx')
  final badField = 0;
}
''',
          sourceFile: 'lib/embed.dart',
          packageName: 'demo_pkg',
          packageRoot: tempRoot,
        ),
        throwsA(isA<EmbedAssetsException>()),
      );

      expect(
        () => parseDeclarations(
          source: '''
abstract final class Dup {
  @EmbedAsset('assets/model.onnx', symbol: 'same_sym')
  static const a = 0;

  @EmbedAsset('assets/robot.xml', symbol: 'same_sym')
  static const b = 0;
}
''',
          sourceFile: 'lib/embed.dart',
          packageName: 'demo_pkg',
          packageRoot: tempRoot,
        ),
        throwsA(isA<EmbedAssetsException>()),
      );
    });
  });
}
