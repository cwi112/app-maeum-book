import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 형식이 틀리면 Codemagic이 오류 없이 파일을 무시해서, TestFlight에 옛 문구가 남는다.
  test('release_notes.json: 올바른 JSON이고 한국어 · 영어 문구가 있다', () {
    final notes = (jsonDecode(File('release_notes.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
    expect(notes.map((n) => n['language']), ['ko', 'en-US']);
    for (final note in notes) {
      final text = note['text'] as String;
      expect(text, matches(RegExp(r'^\d+\.\d+\.\d+ · ')));
      expect(text.length, lessThanOrEqualTo(4000));
      expect(text, isNot(matches(RegExp('[<>]')))); // Apple이 거부하는 문자
    }
  });
}
