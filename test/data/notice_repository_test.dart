import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:maeum_book/data/data.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

void main() {
  late List<http.Request> requests;

  /// 정해 둔 응답만 돌려주는 가짜 서버로 만든 Repository (실제 서버에 접속하지 않음)
  NoticeRepository repositoryWith(http.Response Function(http.Request request) respond) {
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
    return NoticeRepository(client);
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
        {'id': 3, 'title': '점검 안내', 'content': '새벽 2시에\n점검해요'},
      ]),
    );
    final notice = await repository.fetchLatest();
    expect(notice?.id, 3);
    expect(notice?.title, '점검 안내');
    expect(notice?.content, '새벽 2시에\n점검해요');
    expect(requests.single.method, 'GET');
    expect(requests.single.url.path, endsWith('/notices'));
    expect(requests.single.url.queryParameters['order'], startsWith('id.desc'));
    expect(requests.single.url.queryParameters['limit'], '1');
  });

  test('공지가 없으면 null', () async {
    expect(await repositoryWith((r) => json(r, <Object>[])).fetchLatest(), isNull);
  });

  test('표가 없거나 서버 오류 · 인터넷 끊김이면 예외 없이 null', () async {
    expect(await repositoryWith((r) => json(r, {'message': 'not found'}, 404)).fetchLatest(), isNull);
    expect(await repositoryWith((_) => throw http.ClientException('offline')).fetchLatest(), isNull);
  });
}
