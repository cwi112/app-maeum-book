import 'package:maeum_book/data/models/app_notice.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 공지 Repository. 서버(Supabase)의 `notices` 표를 읽기만 한다. (공지 쓰기는 Supabase 대시보드에서)
///
/// 켜져 있는지 · 기간 안인지는 서버의 읽기 규칙(RLS)이 거르므로, 앱은 받은 것을 그대로 띄우면 된다.
class NoticeRepository {
  const NoticeRepository(this._client);

  final SupabaseClient _client;

  /// 지금 띄울 가장 최근 공지. 없거나 읽지 못하면 null. (공지 때문에 앱이 막히거나 오류가 보이지 않게)
  Future<AppNotice?> fetchLatest() async {
    try {
      final rows = await _client.from('notices').select('id, title, content').order('id', ascending: false).limit(1);
      return rows.isEmpty ? null : AppNotice.fromJson(rows.first);
    } catch (_) {
      return null;
    }
  }
}
