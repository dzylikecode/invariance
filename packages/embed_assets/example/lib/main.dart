
import 'dart:convert';

import 'package:embed_assets/embed_assets.dart';

part 'main.g.dart';

@EmbedAsset('assets/hello.txt')
const file1Txt = _$file1Txt;

void main() {
  print('file1Txt: ${utf8.decode(file1Txt.bytes).trim()}');
}
