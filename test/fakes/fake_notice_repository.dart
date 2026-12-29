import 'package:maeum_book/data/data.dart';

/// 인터넷 없이 공지를 흉내 내는 가짜. [popups]는 창으로, [all]은 공지사항 목록으로 그대로 돌려준다.
class FakeNoticeRepository implements NoticeRepository {
  List<AppNotice> popups = [];

  /// 창으로 띄울 공지가 하나일 때 짧게 쓰는 방법
  set notice(AppNotice notice) => popups = [notice];

  List<AppNotice> all = [];

  /// true면 목록 읽기가 실패한다. (인터넷 끊김)
  bool offline = false;

  @override
  Future<List<AppNotice>> fetchPopups() async => popups;

  @override
  Future<List<AppNotice>> fetchAll() async => offline ? throw Exception('offline') : all;
}
