/// 외부 서비스 연결 값 (Supabase · 카카오).
///
/// 값은 코드에 적지 않고 프로젝트 루트의 `.env`에서 빌드할 때 넣는다. (`.env`는 Git에 올라가지 않음)
/// - 실행·빌드: `fvm flutter run --dart-define-from-file=.env` (Android Studio 실행 설정에도 같은 옵션)
/// - 새 PC: `.env.example`을 복사해 `.env`를 만들고 값을 채운다.
/// - CI(Codemagic): 환경 변수 그룹 `app_env` → `scripts/ci/write_env.sh`가 `.env`를 만든다.
///
/// 값을 바꾸면 Hot Reload로는 반영되지 않는다. 앱을 멈췄다가 다시 실행해야 한다.
///
/// ⚠️ 비밀 값(Supabase secret key · DB 비밀번호, 카카오 클라이언트 시크릿)은 앱에 들어가면 안 되므로 .env에도 넣지 않는다.
///    클라이언트 시크릿은 Supabase 대시보드에만 저장돼 있다.
abstract final class AppEnv {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  /// 카카오 네이티브 앱 키. AndroidManifest.xml · Info.plist의 `kakao{키}` scheme도 같은 .env 값으로 채워진다.
  static const String kakaoNativeAppKey = String.fromEnvironment('KAKAO_NATIVE_APP_KEY');

  /// 값이 빠진 채로 실행했으면 바로 알려 준다. (`--dart-define-from-file=.env`를 빼먹은 경우)
  static void ensureConfigured() {
    final missing = <String>[
      if (supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (supabasePublishableKey.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
      if (kakaoNativeAppKey.isEmpty) 'KAKAO_NATIVE_APP_KEY',
    ];
    if (missing.isNotEmpty) {
      throw StateError(
        '환경 값이 없습니다: ${missing.join(', ')}\n'
        '.env 파일을 확인하고 --dart-define-from-file=.env 옵션으로 실행하세요. (.env.example 참고)',
      );
    }
  }
}
