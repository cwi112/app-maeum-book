/// 앱 전체에서 쓰는 고정값 모음.
///
/// 여러 파일에 같은 숫자·문자열을 직접 쓰면 바꿀 때 하나를 빠뜨리기 쉽다.
/// 그래서 "의미 있는 고정값"은 여기 한곳에 이름을 붙여 두고 가져다 쓴다.
///
/// ```dart
/// Text(AppDefine.appName)
/// TextField(maxLength: AppDefine.personNameMaxLength)
/// ```
abstract final class AppDefine {
  // ── 앱 정보 ────────────────────────────
  static const String appName = '마음장부';

  /// 개인정보 처리방침 (스토어 등록 정보 · 설정 › 정보에서 연다). 내용은 docs/PRIVACY_POLICY.md
  ///
  /// 2026-12-02 저장소 이름을 maeum_book → app-maeum-book으로 바꿨다. 1.2.10 이하 앱에는 옛 주소
  /// (cwi112.github.io/maeum_book/privacy)가 들어 있어서, 저장소 cwi112/cwi112.github.io의 넘겨 주기 페이지로 살려 둔다.
  /// 버전 확인 주소(raw.githubusercontent.com)는 GitHub가 옛 이름을 자동으로 넘겨 준다.
  static const String privacyPolicyUrl = 'https://cwi112.github.io/app-maeum-book/privacy';

  /// 최신 버전 정보 JSON 주소. 저장소 main 브랜치의 app_version.json (릴리스 스크립트가 갱신).
  /// 지금 설치된 버전은 여기 적지 않고 기기에서 읽는다. (pubspec.yaml version → 빌드 시 앱에 들어감)
  static const String versionCheckUrl = 'https://raw.githubusercontent.com/cwi112/app-maeum-book/main/app_version.json';

  // ── 데이터베이스 ───────────────────────
  /// 기기에 저장되는 DB 파일 이름 (실제 파일: maeum_book.sqlite)
  static const String databaseName = 'maeum_book';

  // ── 입력 제한 ──────────────────────────
  /// 상대방 이름 최대 글자 수 (DB 컬럼 제한과 같아야 한다)
  static const int personNameMaxLength = 50;

  /// 메모 최대 글자 수
  static const int memoMaxLength = 200;

  /// 경조사 종류 이름 최대 글자 수
  static const int eventTypeNameMaxLength = 10;

  /// 행사 이름 최대 글자 수
  static const int eventTitleMaxLength = 30;

  /// 한 번에 입력할 수 있는 최대 금액 (1억 원)
  static const int amountMax = 100000000;

  // ── 메시지 ─────────────────────────────
}
