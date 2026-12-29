import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/data/data.dart';

/// 메인 화면에 띄울 공지를 정하는 ViewModel. 상태 = 지금 띄울 공지 (없으면 null)
///
/// | 공지 종류 | "확인" | "3일 동안 보지 않기" |
/// |---|---|---|
/// | 기본 | 다시 안 뜸 | (버튼 없음) |
/// | `snooze_3days` 켬 | 앱을 다시 켜면 뜸 | 3일 뒤에 다시 뜸 |
///
/// 띄울 공지가 여러 개면 나중에 등록한 것부터 하나씩: 창을 닫으면 다음 공지가 상태가 된다.
/// 공지를 올리고 내리는 방법은 docs/NOTICE_POPUP.md 참고.
class NoticeViewModel extends BaseViewModel<AppNotice?> {
  /// "확인"을 눌러 다시 띄우지 않을 공지 번호들
  static const confirmedIdsKey = 'notice_confirmed_ids';

  /// "3일 동안 보지 않기"를 고른 공지를 언제까지 숨길지 (공지마다 따로, 1970년부터의 밀리초)
  static String snoozedUntilKey(int noticeId) => 'notice_snoozed_until_$noticeId';

  static const snoozeDuration = Duration(days: 3);

  /// 앱으로 돌아올 때 이 시간 안에 이미 확인했으면 서버에 다시 묻지 않는다. (업데이트 안내와 같은 규칙)
  static const recheckInterval = Duration(minutes: 30);

  /// 한 번 확인할 때 이어서 띄우는 최대 개수. 남은 공지는 다음에 확인할 때 띄운다.
  static const maxPopups = 3;

  DateTime? _lastCheckedAt;

  /// 아직 띄우지 않은 공지들. 맨 앞이 지금 띄울 공지([state])다.
  List<AppNotice> _waiting = const [];

  /// 앱을 켠 뒤 이미 닫은 공지. 앱을 끄기 전에는 다시 띄우지 않는다.
  final Set<int> _closedIds = {};

  List<String> get _confirmedIds => ref.read(sharedPreferencesProvider).getStringList(confirmedIdsKey) ?? const [];

  @override
  AppNotice? build() => null;

  /// 서버에서 공지를 읽는다. [recheckInterval] 안에 이미 읽었으면 건너뛴다.
  Future<void> check() async {
    final now = DateTime.now();
    final last = _lastCheckedAt;
    if (last != null && now.difference(last) < recheckInterval) return;
    _lastCheckedAt = now;

    final notices = await ref.read(noticeRepositoryProvider).fetchPopups();
    if (!ref.mounted) return;
    _setWaiting(notices.where((notice) => !_isHidden(notice.id, now)).take(maxPopups));
  }

  void _setWaiting(Iterable<AppNotice> notices) {
    _waiting = notices.toList();
    state = _waiting.firstOrNull;
  }

  bool _isHidden(int id, DateTime now) {
    if (_closedIds.contains(id) || _confirmedIds.contains('$id')) return true;
    final until = ref.read(sharedPreferencesProvider).getInt(snoozedUntilKey(id));
    return until != null && now.millisecondsSinceEpoch < until;
  }

  /// 공지 창이 닫혔을 때. 다음 공지로 넘어가고, [result]에 따라 언제 다시 띄울지 기억한다.
  /// 버튼을 누르지 않고 닫으면(안드로이드 뒤로 가기) 다음에 앱을 켤 때 다시 띄운다.
  Future<void> close(AppNotice notice, NoticeResult result) async {
    _setWaiting(_waiting.where((waiting) => waiting.id != notice.id));
    final prefs = ref.read(sharedPreferencesProvider);
    if (result == NoticeResult.snoozed) {
      final until = DateTime.now().add(snoozeDuration);
      await prefs.setInt(snoozedUntilKey(notice.id), until.millisecondsSinceEpoch);
      return;
    }
    _closedIds.add(notice.id);
    if (result == NoticeResult.confirmed && !notice.canSnooze) {
      await prefs.setStringList(confirmedIdsKey, [..._confirmedIds, '${notice.id}']);
    }
  }
}

/// 앱 전체에서 하나만 쓴다. (화면이 바뀌어도 상태 유지 → autoDispose 아님)
final noticeViewModelProvider = NotifierProvider<NoticeViewModel, AppNotice?>(NoticeViewModel.new);
