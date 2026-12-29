import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:maeum_book/data/data.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

void main() {
  late List<http.Request> requests;

  /// 정해 둔 응답만 돌려주는 가짜 서버로 만든 Repository (실제 서버에 접속하지 않음)
  NoticeRepository repositoryWith(http.Response Function(http.Request request) respond, {bool isTestApp = false}) {
    requests = [];
    final client = SupabaseClient(
      'https://example.invalid',
      'test-key',
      httpClient: MockClient((request) async {
        requests.add(request);
        return respond(request);
      }),
    );
    addTearDown(client.dispose);
    return NoticeRepository(client, isTestApp: () async => isTestApp);
  }

  http.Response json(http.Request request, Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
    request: request,
  );

  test('가장 최근 공지 하나를 읽는다', () async {
    final repository = repositoryWith(
      (r) => json(r, [
        {'id': 3, 'title': '점검 안내', 'content': '새벽 2시에\n점검해요', 'start_date': '2027-01-04', 'snooze_3days': true},
      ]),
    );
    final notice = await repository.fetchPopup();
    expect(notice?.id, 3);
    expect(notice?.title, '점검 안내');
    expect(notice?.content, '새벽 2시에\n점검해요');
    expect(notice?.startDate, DateTime(2027, 1, 4));
    expect(notice?.canSnooze, isTrue);
    expect(requests.single.method, 'GET');
    // 기간이 끝난 공지는 창으로 띄우지 않는다
    expect(requests.single.url.queryParameters['or'], contains('end_date.gte.'));
    expect(requests.single.url.path, endsWith('/notices'));
    expect(requests.single.url.queryParameters['order'], startsWith('id.desc'));
    expect(requests.single.url.queryParameters['limit'], '1');
  });

  test('공지가 없으면 null', () async {
    expect(await repositoryWith((r) => json(r, <Object>[])).fetchPopup(), isNull);
  });

  test('표가 없거나 서버 오류 · 인터넷 끊김이면 예외 없이 null', () async {
    expect(await repositoryWith((r) => json(r, {'message': 'not found'}, 404)).fetchPopup(), isNull);
    expect(await repositoryWith((_) => throw http.ClientException('offline')).fetchPopup(), isNull);
  });

  test('fetchAll: 기간 조건 없이 최신순으로 읽고, 실패하면 예외', () async {
    final notices = await repositoryWith(
      (r) => json(r, [
        {'id': 2, 'title': '나', 'content': '내용', 'start_date': '2027-01-04', 'snooze_3days': false},
        {'id': 1, 'title': '가', 'content': '내용', 'start_date': '2027-01-01', 'snooze_3days': false},
      ]),
    ).fetchAll();
    expect(notices.map((n) => n.id), [2, 1]);
    expect(requests.single.url.queryParameters.containsKey('or'), isFalse);
    expect(requests.single.url.queryParameters['order'], startsWith('start_date.desc'));

    expect(repositoryWith((r) => json(r, {'message': 'x'}, 400)).fetchAll(), throwsException);
  });

  test('테스트 전용 공지: 앱스토어 앱은 빼고 읽고, 테스트 앱은 모두 읽는다', () async {
    for (final isTestApp in [false, true]) {
      final expected = isTestApp ? null : 'eq.false';
      final repository = repositoryWith((r) => json(r, <Object>[]), isTestApp: isTestApp);
      await repository.fetchPopup();
      await repository.fetchAll();
      expect(requests.map((r) => r.url.queryParameters['is_test']), [expected, expected]);
    }
  });

  test('테스트 앱 판단: TestFlight만 true, 앱스토어와 모르는 곳은 false', () {
    expect(NoticeRepository.isTestInstaller('com.apple.testflight'), isTrue);
    expect(NoticeRepository.isTestInstaller('com.apple'), isFalse);
    expect(NoticeRepository.isTestInstaller('com.android.vending'), isFalse);
    expect(NoticeRepository.isTestInstaller(null), isFalse);
  });

  test('koreanDate: 휴대폰 시간대와 상관없이 한국 날짜', () {
    expect(NoticeRepository.koreanDate(DateTime.utc(2027, 1, 4, 14, 59)), '2027-01-04');
    expect(NoticeRepository.koreanDate(DateTime.utc(2027, 1, 4, 15)), '2027-01-05');
  });
}
