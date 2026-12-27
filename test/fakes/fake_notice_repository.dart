import 'package:maeum_book/data/data.dart';

/// 인터넷 없이 공지를 흉내 내는 가짜. [notice]에 넣은 공지를 그대로 돌려준다.
class FakeNoticeRepository implements NoticeRepository {
  AppNotice? notice;

  @override
  Future<AppNotice?> fetchLatest() async => notice;
}
