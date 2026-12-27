import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/data/data.dart';

/// 메인 화면에 띄울 공지를 정하는 ViewModel. 상태 = 지금 띄울 공지 (없으면 null)
///
/// 공지를 올리고 내리는 방법은 docs/NOTICE_POPUP.md 참고.
class NoticeViewModel extends BaseViewModel<AppNotice?> {
  /// "확인"을 누른 공지 번호들. 같은 공지는 다시 띄우지 않는다.
  static const confirmedIdsKey = 'notice_confirmed_ids';

  /// 앱으로 돌아올 때 이 시간 안에 이미 확인했으면 서버에 다시 묻지 않는다. (업데이트 안내와 같은 규칙)
  static const recheckInterval = Duration(minutes: 30);

  DateTime? _lastCheckedAt;

  List<String> get _confirmedIds => ref.read(sharedPreferencesProvider).getStringList(confirmedIdsKey) ?? const [];

  @override
  AppNotice? build() => null;

  /// 서버에서 공지를 읽는다. [recheckInterval] 안에 이미 읽었으면 건너뛴다.
  Future<void> check() async {
    final now = DateTime.now();
    final last = _lastCheckedAt;
    if (last != null && now.difference(last) < recheckInterval) return;
    _lastCheckedAt = now;

    final notice = await ref.read(noticeRepositoryProvider).fetchLatest();
    if (!ref.mounted) return;
    state = (notice == null || _confirmedIds.contains('${notice.id}')) ? null : notice;
  }

  /// 공지 창이 닫혔을 때. [confirmed]: "확인"을 눌렀으면 true → 이 공지는 다시 띄우지 않는다.
  /// 확인 없이 닫혔으면(안드로이드 뒤로 가기 등) 지금만 닫고 다음에 앱을 켤 때 다시 띄운다.
  Future<void> close(AppNotice notice, {required bool confirmed}) async {
    state = null;
    if (!confirmed) return;
    await ref.read(sharedPreferencesProvider).setStringList(confirmedIdsKey, [..._confirmedIds, '${notice.id}']);
  }
}

/// 앱 전체에서 하나만 쓴다. (화면이 바뀌어도 상태 유지 → autoDispose 아님)
final noticeViewModelProvider = NotifierProvider<NoticeViewModel, AppNotice?>(NoticeViewModel.new);
