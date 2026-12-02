import 'package:maeum_book/data/data.dart';

/// 인터넷 없이 업데이트 안내를 흉내 내는 가짜. [prompt]에 넣은 안내를 그대로 돌려준다.
class FakeAppUpdateRepository extends AppUpdateRepository {
  FakeAppUpdateRepository() : super(versionUrl: 'https://example.invalid/app_version.json');

  AppUpdatePrompt? prompt;

  @override
  Future<String> currentVersion() async => '1.0.0';

  @override
  Future<AppUpdatePrompt?> checkPrompt() async => prompt;
}
