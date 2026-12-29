// 기능별 기획 · 디자인 페이지에 넣을 화면을 찍는 생성기.
//
// 진짜 앱을 가짜 서버 · 메모리 장부로 켜서, features.dart에 적은 상태마다 화면을 한 장씩 저장한다.
// 직접 돌리지 말고 아래 명령을 쓴다. (화면 찍기 → HTML 한 파일로 묶기까지 한 번에)
//
//   fvm dart run tool/build_feature_spec.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:maeum_book/app.dart';
import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/data/data.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test/fakes/fake_export_file_service.dart';
import '../support.dart';
import 'env.dart';
import 'features.dart';

/// 찍은 화면과 글이 모이는 폴더 (build 아래라 Git에 올라가지 않는다)
const _output = 'build/feature_spec';

/// 화면 1칸을 몇 점으로 찍을지. 크게 하면 선명해지지만 HTML이 무거워진다.
/// (화면 너비 392 · 높이 4의 배수와 곱해 딱 떨어지는 값)
const _pixelRatio = 1.75;

/// 모든 상태를 [of]묶음으로 나눈 것 중 [part]번째(0부터)를 찍는다.
void captureFeatureSpecs({required int part, required int of}) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    await loadAppFonts();
    Directory(_output).createSync(recursive: true);
    if (part != 0) return; // 글은 한 번만 저장한다
    File('$_output/spec.json').writeAsStringSync(jsonEncode([for (final f in specFeatures) _featureJson(f)]));
  });

  final all = [
    for (final feature in specFeatures)
      for (final group in feature.groups)
        for (final state in group.states) (feature, state),
  ];
  for (final (index, (feature, state)) in all.indexed) {
    if (index % of != part) continue;
    testWidgets('${feature.id}/${state.id}', (tester) => _capture(tester, feature, state));
  }
}

Map<String, Object?> _featureJson(SpecFeature f) => {
  'id': f.id,
  'name': f.name,
  'purpose': f.purpose,
  'entry': f.entry,
  'flow': f.flow,
  'inOrder': f.inOrder,
  'rules': f.rules,
  'design': f.design,
  'tables': [
    for (final t in f.tables) {'title': t.title, 'head': t.head, 'rows': t.rows},
  ],
  'groups': [
    for (final g in f.groups)
      {
        'title': g.title,
        'states': [
          for (final s in g.states)
            {
              'id': '${f.id}_${s.id}',
              'title': s.title,
              'when': s.when,
              'points': s.points,
              'platform': s.platform == TargetPlatform.iOS ? 'iPhone' : 'Android',
              'dark': s.dark,
              'height': s.height,
            },
        ],
      },
  ],
};

Future<void> _capture(WidgetTester tester, SpecFeature feature, SpecState state) async {
  final ios = state.platform == TargetPlatform.iOS;
  debugDefaultTargetPlatformOverride = state.platform;
  debugDisableShadows = false; // 테스트는 기본으로 그림자를 검은 테두리로 그린다
  tester.view.devicePixelRatio = _pixelRatio;
  tester.view.physicalSize = Size(392, state.height) * _pixelRatio;
  // 상태 표시줄 · 아래쪽 홈 막대 자리
  tester.view.padding = tester.view.viewPadding = FakeViewPadding(
    top: (ios ? 47 : 28) * _pixelRatio,
    bottom: (ios ? 34 : 16) * _pixelRatio,
  );

  AppDatabase memoryDb() => AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
  final photoRoot = Directory.systemTemp.createTempSync('spec_photos_');
  final env = SpecEnv(tester: tester, guestDb: memoryDb(), memberDb: memoryDb(), photoRoot: photoRoot)
    ..member = state.member;

  if (state.data == SpecData.samples) {
    await env.real(() => SampleData.insertInto(env.db, now: DateTime.now()));
  }
  if (state.member) await env.auth.signInWithKakao();
  await state.before?.call(env);
  if (state.member) await env.copyToServer(env.memberDb);

  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({if (!state.start) 'guest_mode': true, if (state.dark) 'theme_mode': 'dark'});
  final prefs = await SharedPreferences.getInstance();
  env.container = ProviderContainer(
    overrides: [
      guestDatabaseProvider.overrideWithValue(env.guestDb),
      memberDatabaseProvider.overrideWith((ref, _) => env.memberDb),
      serverStoreProvider.overrideWithValue(env.server),
      isOnlineProvider.overrideWith((ref) => env.online.stream),
      authRepositoryProvider.overrideWithValue(env.auth),
      sharedPreferencesProvider.overrideWithValue(prefs),
      exportFileServiceProvider.overrideWithValue(FakeExportFileService()),
      photoRootProvider.overrideWithValue(() async => photoRoot),
      photoPickerProvider.overrideWithValue(env.picker),
      appUpdateRepositoryProvider.overrideWithValue(env.updates),
      noticeRepositoryProvider.overrideWithValue(env.notices),
    ],
  );

  final screenKey = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: screenKey,
      child: UncontrolledProviderScope(container: env.container, child: const App()),
    ),
  );
  await env.settle();
  if (state.tab case final tab?) await env.tap(tab);
  if (state.push case final route?) await env.push(route(env));
  await state.act?.call(env);

  // 그림(아이콘 · 사진)이 다 그려진 뒤에 찍는다.
  for (final element in find.byType(Image).evaluate().toList()) {
    final image = (element.widget as Image).image;
    await tester.runAsync(() => precacheImage(image, element));
  }
  await tester.pump(const Duration(milliseconds: 50));
  final boundary = screenKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final picture = img.Image.fromBytes(width: image.width, height: image.height, bytes: bytes.buffer, numChannels: 4);
    image.dispose();
    File('$_output/${feature.id}_${state.id}.jpg').writeAsBytesSync(img.encodeJpg(picture, quality: 82));
  });

  // 붙잡아 둔 일을 끝내고 정리한다.
  env.release();
  await env.settle();
  await tester.pumpWidget(const SizedBox.shrink());
  env.container.dispose();
  await tester.runAsync(env.close);
  await tester.pump(const Duration(seconds: 20)); // 남은 타이머 (안내 띠 · 요청 시간 제한)
  try {
    photoRoot.deleteSync(recursive: true);
  } on FileSystemException catch (_) {} // 윈도우에서 파일을 아직 쥐고 있으면 임시 폴더라 그냥 둔다
  debugDefaultTargetPlatformOverride = null;
  debugDisableShadows = true;
  tester.view.reset();
}
