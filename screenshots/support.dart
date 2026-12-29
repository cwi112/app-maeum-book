// 화면을 그림으로 만드는 생성기들이 함께 쓰는 것: 글꼴 불러오기 · 화환 그림
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
  }
  await loader.load();
}

/// 앱 글꼴 · 아이콘을 불러온다. (테스트 환경은 기본으로 네모만 그린다)
Future<void> loadAppFonts() async {
  const pretendard = [
    'assets/fonts/Pretendard-Regular.otf',
    'assets/fonts/Pretendard-Medium.otf',
    'assets/fonts/Pretendard-SemiBold.otf',
    'assets/fonts/Pretendard-Bold.otf',
  ];
  await _loadFont('Pretendard', pretendard);
  await _loadFont('GowunBatang', ['assets/fonts/GowunBatang-Regular.ttf', 'assets/fonts/GowunBatang-Bold.ttf']);
  await _loadFont('MaterialIcons', ['.fvm/flutter_sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  // "OS 기본 서체"를 쓰는 글자: 테스트 환경에는 시스템 서체가 없어서 Pretendard로 대신 그린다.
  for (final family in [
    'FlutterTest',
    'Roboto',
    'CupertinoSystemText',
    'CupertinoSystemDisplay',
    '.SF Pro Text',
    '.SF Pro Display',
    '.SF UI Text',
    '.SF UI Display',
  ]) {
    await _loadFont(family, pretendard);
  }
}

/// 화환 그림 한 장 (JPEG). 받침대 위 둥근 꽃 장식 + 리본. 번호마다 꽃 색이 다르다.
Uint8List wreathPhoto(int seed, int size) {
  final random = Random(seed);
  const backgrounds = [(246, 238, 229), (241, 236, 228), (247, 236, 234), (236, 240, 232)];
  const flowerSets = [
    [(255, 255, 255), (247, 205, 210), (255, 236, 190)],
    [(255, 255, 255), (250, 222, 160), (240, 180, 150)],
    [(255, 250, 245), (236, 200, 230), (255, 255, 255)],
    [(255, 255, 255), (214, 232, 250), (250, 240, 200)],
  ];
  final (br, bg, bb) = backgrounds[seed % backgrounds.length];
  final image = img.Image(width: size, height: size)..clear(img.ColorRgb8(br, bg, bb));
  final cx = size ~/ 2;
  final cy = (size * 0.42).round();
  final ring = size * 0.27;

  // 받침대 (나무 다리 세 개)
  final wood = img.ColorRgb8(150, 110, 80);
  for (final dx in [-0.18, 0.0, 0.18]) {
    img.drawLine(
      image,
      x1: cx,
      y1: cy + (ring * 0.7).round(), // 꽃 고리 아래에서 시작 (고리 뒤로 숨겨진 받침대)
      x2: cx + (dx * size).round(),
      y2: (size * 0.96).round(),
      color: wood,
      thickness: size / 70,
      antialias: true,
    );
  }
  // 잎 고리
  for (var a = 0.0; a < pi * 2; a += pi / 14) {
    final green = [
      img.ColorRgb8(96, 138, 92),
      img.ColorRgb8(120, 160, 110),
      img.ColorRgb8(80, 120, 84),
    ][random.nextInt(3)];
    img.fillCircle(
      image,
      x: cx + (cos(a) * ring).round(),
      y: cy + (sin(a) * ring).round(),
      radius: (size * 0.075).round(),
      color: green,
      antialias: true,
    );
  }
  // 꽃 (고리 위에 겹겹이)
  final flowers = flowerSets[seed % flowerSets.length];
  for (var a = 0.0; a < pi * 2; a += pi / 9) {
    final (r, g, b) = flowers[random.nextInt(flowers.length)];
    final jitter = (random.nextDouble() - 0.5) * size * 0.04;
    img.fillCircle(
      image,
      x: cx + (cos(a) * (ring + jitter)).round(),
      y: cy + (sin(a) * (ring + jitter)).round(),
      radius: (size * 0.058).round(),
      color: img.ColorRgb8(r, g, b),
      antialias: true,
    );
  }
  // 가운데 리본 띠 두 줄
  final ribbon = img.ColorRgb8(255, 252, 246);
  // 리본: 꽃 고리 아래쪽에 매달려 조금 벌어지며 내려온다. (보낸 분 이름이 적히는 띠)
  final top = cy + (ring * 0.85).round();
  img.fillPolygon(
    image,
    vertices: [
      img.Point(cx - size * 0.05, top),
      img.Point(cx - size * 0.01, top),
      img.Point(cx - size * 0.06, size * 0.9),
      img.Point(cx - size * 0.12, size * 0.88),
    ],
    color: ribbon,
  );
  img.fillPolygon(
    image,
    vertices: [
      img.Point(cx + size * 0.01, top),
      img.Point(cx + size * 0.05, top),
      img.Point(cx + size * 0.12, size * 0.88),
      img.Point(cx + size * 0.06, size * 0.9),
    ],
    color: ribbon,
  );
  return img.encodeJpg(image, quality: 90);
}
