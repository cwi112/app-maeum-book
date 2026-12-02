import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/data/data.dart';

/// 앱을 켤 때 · 앱으로 돌아올 때 업데이트 안내를 띄울지 정하는 ViewModel. 상태 = 지금 띄울 안내 (없으면 null)
///
/// 기준은 저장소의 `app_version.json` (minVersion = 강제, recommendVersion = 권장).
/// 값을 바꾸는 방법은 `scripts/update-popup.ps1`과 docs/UPDATE_POPUP.md 참고.
class UpdateGateViewModel extends BaseViewModel<AppUpdatePrompt?> {
  /// 권장 안내에서 "나중에"를 누른 버전. 같은 버전으로는 다시 띄우지 않는다.
  static const skippedVersionKey = 'update_skipped_version';

  /// 앱으로 돌아올 때 이 시간 안에 이미 확인했으면 다시 확인하지 않는다. (GitHub 파일도 약 5분 캐시됨)
  static const recheckInterval = Duration(minutes: 30);

  DateTime? _lastCheckedAt;

  @override
  AppUpdatePrompt? build() => null;

  /// 서버의 버전 정보를 확인한다. [ignoreInterval]이 false면 [recheckInterval] 안의 재확인은 건너뛴다.
  Future<void> check({bool ignoreInterval = false}) async {
    final now = DateTime.now();
    final last = _lastCheckedAt;
    if (!ignoreInterval && last != null && now.difference(last) < recheckInterval) return;
    _lastCheckedAt = now;

    final prompt = await ref.read(appUpdateRepositoryProvider).checkPrompt();
    if (!ref.mounted) return;
    // 이미 강제 안내 중이면 인터넷이 끊겨 확인에 실패(null)해도 풀어 주지 않는다. (업데이트하면 앱이 다시 켜짐)
    if (prompt == null && (state?.isRequired ?? false)) return;
    final skipped = ref.read(sharedPreferencesProvider).getString(skippedVersionKey);
    if (prompt != null && !prompt.isRequired && prompt.version == skipped) {
      state = null;
      return;
    }
    state = prompt;
  }

  /// 권장 안내의 "나중에": 닫고, 이 버전으로는 다시 띄우지 않는다. (강제 안내는 닫을 수 없음)
  Future<void> later() async {
    final prompt = state;
    if (prompt == null || prompt.isRequired) return;
    state = null;
    await ref.read(sharedPreferencesProvider).setString(skippedVersionKey, prompt.version);
  }
}

/// 앱 전체에서 하나만 쓴다. (화면이 바뀌어도 상태 유지 → autoDispose 아님)
final updateGateViewModelProvider = NotifierProvider<UpdateGateViewModel, AppUpdatePrompt?>(UpdateGateViewModel.new);
