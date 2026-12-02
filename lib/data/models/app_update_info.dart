/// 서버(저장소의 `app_version.json`)에 올려 둔 버전 정보.
///
/// ```json
/// {
///   "latestVersion": "1.2.11",
///   "minVersion": "1.2.11",
///   "recommendVersion": "",
///   "iosUrl": "https://apps.apple.com/app/id6839007793",
///   "androidUrl": "https://github.com/cwi112/app-maeum-book/releases/latest"
/// }
/// ```
/// | 항목 | 뜻 | 누가 바꾸나 |
/// |---|---|---|
/// | latestVersion | 최신 버전. 설정 › 앱 정보에서 비교 | 릴리스 스크립트(release.ps1)가 자동으로 |
/// | minVersion | 이보다 낮으면 앱을 켤 때 **닫을 수 없는** 업데이트 창 (강제 업데이트). 비우면 끔 | `scripts/update-popup.ps1` |
/// | recommendVersion | 이보다 낮으면 앱을 켤 때 **"나중에"가 있는** 업데이트 창 (버전마다 한 번). 비우면 끔 | `scripts/update-popup.ps1` |
/// | iosUrl · androidUrl | 업데이트 버튼을 누르면 가는 곳 | 직접 |
///
/// 이 파일만 고치면 되고, 앱을 다시 배포할 필요는 없다. iOS는 App Store 앱 페이지로 보낸다. (2026-12-01 출시 전에는 TestFlight)
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    this.minVersion,
    this.recommendVersion,
    this.iosUrl,
    this.androidUrl,
  });

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) => AppUpdateInfo(
    latestVersion: json['latestVersion'] as String,
    minVersion: _blankToNull(json['minVersion'] as String?),
    recommendVersion: _blankToNull(json['recommendVersion'] as String?),
    iosUrl: json['iosUrl'] as String?,
    androidUrl: json['androidUrl'] as String?,
  );

  static String? _blankToNull(String? value) => (value == null || value.trim().isEmpty) ? null : value.trim();

  /// 최신 버전 (예: 1.0.2)
  final String latestVersion;

  /// 강제 업데이트 기준 버전. 설치된 버전이 이보다 낮으면 앱을 쓸 수 없다. null이면 끔
  final String? minVersion;

  /// 권장 업데이트 기준 버전. 설치된 버전이 이보다 낮으면 "나중에"가 있는 안내를 띄운다. null이면 끔
  final String? recommendVersion;

  /// iOS에서 업데이트하러 갈 주소
  final String? iosUrl;

  /// Android에서 업데이트하러 갈 주소
  final String? androidUrl;
}

/// 업데이트 확인 결과. (설정 › 앱 정보)
sealed class AppUpdateResult {
  const AppUpdateResult();
}

/// 이미 최신 버전
final class AppUpToDate extends AppUpdateResult {
  const AppUpToDate();
}

/// 새 버전이 있음. [url]이 null이면 이 기기에서 업데이트하러 갈 곳이 없다.
final class AppUpdateAvailable extends AppUpdateResult {
  const AppUpdateAvailable({required this.latestVersion, this.url});

  final String latestVersion;
  final String? url;
}

/// 확인하지 못함 (인터넷 연결 없음 등)
final class AppUpdateCheckFailed extends AppUpdateResult {
  const AppUpdateCheckFailed();
}

/// 앱을 켤 때 띄울 업데이트 안내. 띄울 것이 없으면 null로 다룬다.
final class AppUpdatePrompt {
  const AppUpdatePrompt({required this.isRequired, required this.version, this.url});

  /// true: 강제(닫을 수 없음), false: 권장("나중에" 있음)
  final bool isRequired;

  /// 기준 버전 (강제면 minVersion, 권장이면 recommendVersion). "나중에"를 누른 버전을 기억하는 데 쓴다.
  final String version;

  /// 업데이트하러 갈 주소. null이면 갈 곳이 없어 버튼을 숨긴다.
  final String? url;
}
