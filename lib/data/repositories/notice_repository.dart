import 'package:flutter/foundation.dart';
import 'package:maeum_book/data/models/app_notice.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 공지 Repository. 서버(Supabase)의 `notices` 표를 읽기만 한다. (공지 쓰기는 Supabase 대시보드에서)
///
/// 꺼 둔 공지와 시작일 전 공지는 서버의 읽기 규칙(RLS)이 걸러서 앱에 오지 않는다.
class NoticeRepository {
  const NoticeRepository(this._client, {this._isTestApp = detectTestApp});

  final SupabaseClient _client;

  /// 테스트 앱인지. true일 때만 테스트 전용 공지(`is_test`)도 읽는다.
  final Future<bool> Function() _isTestApp;

  /// 개발 중인 앱(디버그)이거나 TestFlight로 설치한 앱이면 true.
  /// 앱스토어 앱이거나 알 수 없으면 false. (테스트 공지가 사용자에게 보이지 않게)
  static Future<bool> detectTestApp() async {
    if (kDebugMode) return true;
    try {
      return isTestInstaller((await PackageInfo.fromPlatform()).installerStore);
    } catch (_) {
      return false;
    }
  }

  /// 설치한 곳이 TestFlight인지 (아이폰: TestFlight `com.apple.testflight`, 앱스토어 `com.apple`)
  static bool isTestInstaller(String? installerStore) => installerStore == 'com.apple.testflight';

  /// 이 앱이 볼 수 있는 공지. 테스트 앱이 아니면 테스트 전용 공지를 뺀다.
  /// 조건을 만드는 중인 쿼리를 그대로 돌려주면 그 자리에서 실행되어 버려서, 괄호(레코드)로 한 번 감싼다.
  Future<(PostgrestFilterBuilder<PostgrestList>,)> _visible() async {
    final query = _client.from('notices').select(_columns);
    return (await _isTestApp() ? query : query.eq('is_test', false),);
  }

  static const _columns = 'id, title, content, start_date, snooze_3days';

  /// 한 번에 읽는 공지의 최대 개수 (공지사항 목록 · 창)
  static const listLimit = 50;

  /// 창으로 띄울 수 있는 공지들. 나중에 등록한 것부터, 기간이 끝난 공지는 빼고 찾는다.
  /// 이미 확인한 공지도 들어 있으니, 무엇을 띄울지는 NoticeViewModel이 고른다.
  /// 없거나 읽지 못하면 빈 목록. (공지 때문에 앱이 막히거나 오류가 보이지 않게)
  Future<List<AppNotice>> fetchPopups() async {
    try {
      final (query,) = await _visible();
      final rows = await query
          .or('end_date.is.null,end_date.gte.${koreanDate(DateTime.now())}')
          .order('id', ascending: false)
          .limit(listLimit);
      return rows.map(AppNotice.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }

  /// 공지사항 목록: 기간이 끝난 공지까지 최신순. 읽지 못하면 예외. (화면이 "다시 시도"를 보여 준다)
  Future<List<AppNotice>> fetchAll() async {
    final (query,) = await _visible();
    final rows = await query.order('start_date', ascending: false).order('id', ascending: false).limit(listLimit);
    return rows.map(AppNotice.fromJson).toList();
  }

  /// [now]의 한국 날짜 (예: 2027-01-05). 공지 기간은 휴대폰 시간대와 상관없이 한국 시간 기준이다.
  static String koreanDate(DateTime now) =>
      now.toUtc().add(const Duration(hours: 9)).toIso8601String().substring(0, 10);
}
