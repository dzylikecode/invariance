import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  // 子进程读取原生嵌入文本，完整比较 UTF-8 资源和末尾换行。
  test('Embedded text matches the complete resource', () async {
    await inTestProject('embed', (packageUri) async {
      final expected = await File.fromUri(
        packageUri.resolve('assets/file1.txt'),
      ).readAsString();
      final rootBytes = await File.fromUri(
        packageUri.resolve('assets/file1.txt'),
      ).readAsBytes();
      final nestedBytes = await File.fromUri(
        packageUri.resolve('assets/fold1/file1.txt'),
      ).readAsBytes();
      // dart format off
      final output = await runDart(
        packageUri: packageUri,
        target: 'example/main.dart',
      );                                                                  expect(output, equals(expected));
      final copies = await _readAssetCopies(packageUri);                    expect(copies, equals(_expectedCopies(rootBytes, nestedBytes)));
      // dart format on
    });
  }, timeout: const Timeout(Duration(minutes: 5)));

  // 仅修改临时副本，检查二进制资源的只读视图和可修改副本。
  test('Binary assets expose read-only bytes and mutable clones', () async {
    await inTestProject('embed', (packageUri) async {
      final rootBytes = await File.fromUri(
        packageUri.resolve('assets/file1.txt'),
      ).readAsBytes();
      const nestedBytes = [0x00, 0xff, 0x41, 0x80, 0x00, 0x7f];
      await File.fromUri(packageUri.resolve('assets/fold1/file1.txt'))
          .writeAsBytes(nestedBytes);

      // dart format off
      final copies = await _readAssetCopies(packageUri);                    expect(copies, equals(_expectedCopies(rootBytes, nestedBytes)));
      // dart format on
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}

List<Map<String, Object>> _expectedCopies(
  List<int> rootBytes,
  List<int> nestedBytes,
) => [
  for (final bytes in [rootBytes, nestedBytes])
    {
      'length': bytes.length,
      'bytes': base64Encode(bytes),
      'clone': base64Encode(bytes),
      'afterMutation': base64Encode(bytes),
    },
];

Future<Object?> _readAssetCopies(Uri packageUri) async {
  await File.fromUri(packageUri.resolve('example/assets_probe.dart'))
      .writeAsString('''
import 'dart:convert';

import 'package:embed/embed.dart';

void main() {
  final results = <Map<String, Object>>[];
  for (final asset in [Assets.file1Txt, Assets.fold1File1Txt]) {
    final bytes = asset.bytes;
    if (bytes.isNotEmpty) {
      try {
        bytes[0] ^= 0xff;
        throw StateError('Embedded bytes must be read-only');
      } on UnsupportedError {
        // 只读视图应拒绝写入。
      }
    }
    final copy = asset.clone();
    final original = base64Encode(copy);
    if (copy.isNotEmpty) copy[0] ^= 0xff;
    results.add({
      'length': asset.length,
      'bytes': base64Encode(bytes),
      'clone': original,
      'afterMutation': base64Encode(asset.bytes),
    });
  }
  print(jsonEncode(results));
}
''');
  return jsonDecode(
    await runDart(packageUri: packageUri, target: 'example/assets_probe.dart'),
  );
}
