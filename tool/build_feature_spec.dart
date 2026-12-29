// 기능별 기획 · 디자인 페이지를 만든다. 약 1분 걸린다.
//
//   fvm dart run tool/build_feature_spec.dart [저장할 파일.html]
//
// 1. 진짜 앱 화면을 상태마다 찍는다. (screenshots/feature_spec, 네 묶음으로 나눠 동시에)
// 2. 글과 그림을 tool/feature_spec_template.html에 넣어 파일 하나로 묶는다.
//
// 글과 상태 목록은 screenshots/feature_spec/features.dart에서 고친다.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

const _shots = 'build/feature_spec';

Future<void> main(List<String> args) async {
  final output = File(args.isEmpty ? '$_shots/maeum_book_feature_spec.html' : args.first);

  // 지난번에 찍은 그림이 섞이지 않게 비우고 시작한다. (이 명령이 만든 폴더)
  final folder = Directory(_shots);
  if (folder.existsSync()) {
    for (final file in folder.listSync().whereType<File>()) {
      if (file.path.endsWith('.jpg') || file.path.endsWith('spec.json')) file.deleteSync();
    }
  }

  print('화면을 찍는 중이에요...');
  final result = await Process.run(
    'fvm',
    ['flutter', 'test', 'screenshots/feature_spec', '--concurrency', '4', '--timeout', '60s'],
    runInShell: true,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  if (result.exitCode != 0) {
    print(result.stdout);
    print(result.stderr);
    print('화면을 찍다가 실패해서 파일을 만들지 않았어요.');
    exit(1);
  }

  final features = (jsonDecode(File('$_shots/spec.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
  final states = [
    for (final feature in features)
      for (final group in (feature['groups'] as List).cast<Map<String, dynamic>>())
        ...(group['states'] as List).cast<Map<String, dynamic>>(),
  ];
  for (final state in states) {
    final picture = File('$_shots/${state['id']}.jpg').readAsBytesSync();
    state['image'] = 'data:image/jpeg;base64,${base64Encode(picture)}';
  }

  final version = RegExp(
    r'^version: ([\d.]+)',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())![1]!;
  final today = DateTime.now().toIso8601String().substring(0, 10);
  final html = File('tool/feature_spec_template.html')
      .readAsStringSync()
      .replaceFirst('<!--VERSION-->', version)
      .replaceFirst('<!--DATE-->', today)
      .replaceFirst('<!--DATA-->', jsonEncode(features).replaceAll('<', r'\u003c'));
  output.parent.createSync(recursive: true);
  output.writeAsStringSync(html);
  final size = (output.lengthSync() / 1024 / 1024).toStringAsFixed(1);
  print('완성: ${output.path} (기능 ${features.length}개 · 화면 ${states.length}장 · ${size}MB)');
}
