import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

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

  group('reconcilePackage', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('embed_assets_test_');
      File(p.join(tempRoot.path, 'pubspec.yaml')).writeAsStringSync(
        'name: demo_pkg\nenvironment:\n  sdk: ^3.13.0\n',
      );
      Directory(p.join(tempRoot.path, 'assets')).createSync(recursive: true);
      Directory(p.join(tempRoot.path, 'lib', 'src')).createSync(recursive: true);
      File(p.join(tempRoot.path, 'assets', 'model.onnx')).writeAsBytesSync([1, 2, 3]);
      File(p.join(tempRoot.path, 'assets', 'robot.xml')).writeAsStringSync('<mujoco/>');
    });

    tearDown(() {
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    test('generates header, per-asset C23 #embed units, and part file', () {
      File(p.join(tempRoot.path, 'lib', 'src', 'assets.dart')).writeAsStringSync('''
import 'package:embed_assets/embed_assets.dart';

part 'assets.g.dart';

abstract final class RawAssets {
  @EmbedAsset('assets/model.onnx')
  static const model = _\$model;

  @EmbedAsset('assets/robot.xml', symbol: 'custom_robot_xml')
  static const robotXml = _\$robotXml;
}
''');

      final first = reconcilePackage(packageRoot: tempRoot);
      expect(first.declarations, hasLength(2));
      expect(first.writtenFiles, [
        'include/demo_pkg_assets.h',
        'lib/src/assets.g.dart',
        'lib/src/native/demo_pkg_assets.g.dart',
        'lib/src/native/demo_pkg_assets.record_use_mapping.g.dart',
        'src/embedded/custom_robot_xml.c',
        'src/embedded/demo_pkg_assets_assets_model_onnx.c',
      ]);

      final cUnit = File(
        p.join(tempRoot.path, 'src', 'embedded', 'demo_pkg_assets_assets_model_onnx.c'),
      ).readAsStringSync();
      expect(cUnit, contains('#embed "../../assets/model.onnx"'));

      final check = reconcilePackage(packageRoot: tempRoot, checkOnly: true);
      expect(check.hasDrift, isFalse);

      final removed = cleanGeneratedFiles(tempRoot);
      expect(removed, hasLength(6));
      expect(
        File(p.join(tempRoot.path, 'lib', 'src', 'assets.dart')).existsSync(),
        isTrue,
      );
    });

    test('rejects non-const declarations and duplicate symbols', () {
      File(p.join(tempRoot.path, 'lib', 'src', 'assets.dart')).writeAsStringSync('''
import 'package:embed_assets/embed_assets.dart';

class Bad {
  @EmbedAsset('assets/model.onnx')
  final badField = 0;
}
''');
      expect(
        () => reconcilePackage(packageRoot: tempRoot),
        throwsA(isA<EmbedAssetsException>()),
      );

      File(p.join(tempRoot.path, 'lib', 'src', 'assets.dart')).writeAsStringSync('''
import 'package:embed_assets/embed_assets.dart';

abstract final class Dup {
  @EmbedAsset('assets/model.onnx', symbol: 'same_sym')
  static const a = 0;

  @EmbedAsset('assets/robot.xml', symbol: 'same_sym')
  static const b = 0;
}
''');
      expect(
        () => reconcilePackage(packageRoot: tempRoot),
        throwsA(isA<EmbedAssetsException>()),
      );
    });
  });
}
