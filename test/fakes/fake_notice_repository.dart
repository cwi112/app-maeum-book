import 'package:maeum_book/data/data.dart';

/// 인터넷 없이 공지를 흉내 내는 가짜. [notice]는 창으로, [all]은 공지사항 목록으로 그대로 돌려준다.
class FakeNoticeRepository implements NoticeRepository {
  AppNotice? notice;
  List<AppNotice> all = [];

  /// true면 목록 읽기가 실패한다. (인터넷 끊김)
  bool offline = false;

  @override
  Future<AppNotice?> fetchPopup() async => notice;

  @override
  Future<List<AppNotice>> fetchAll() async => offline ? throw Exception('offline') : all;
}
