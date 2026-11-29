// 스토어 이미지(store_assets)의 투명도(알파) 채널을 없앤다. App Store는 알파가 있는 스크린샷을 거부한다.
// 사용: fvm dart run tool/flatten_store_assets.dart   (스크린샷을 --update-goldens로 새로 만든 뒤 매번)
import 'dart:io';

import 'package:image/image.dart' as img;

void main(List<String> args) {
  var n = 0;
  for (final e in Directory(args.isEmpty ? 'store_assets' : args[0]).listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.png')) continue;
    final src = img.decodePng(e.readAsBytesSync())!;
    if (src.numChannels == 3) continue;
    final out = img.Image(width: src.width, height: src.height, numChannels: 3);
    for (final p in src) {
      out.setPixelRgb(p.x, p.y, p.r, p.g, p.b);
    }
    e.writeAsBytesSync(img.encodePng(out));
    n++;
  }
  stdout.writeln('알파 채널을 없앤 파일: $n개');
}
