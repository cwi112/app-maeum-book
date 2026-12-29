import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/data/data.dart';

/// 공지사항 목록 ViewModel. 화면을 열 때마다 서버에서 새로 읽는다.
class NoticeListViewModel extends BaseAsyncViewModel<List<AppNotice>> {
  @override
  Future<List<AppNotice>> load() => ref.read(noticeRepositoryProvider).fetchAll();
}

/// retry 끔: 실패하면 몰래 다시 시도하지 않고 바로 "다시 시도" 버튼을 보여 준다.
final noticeListViewModelProvider = AsyncNotifierProvider.autoDispose<NoticeListViewModel, List<AppNotice>>(
  NoticeListViewModel.new,
  retry: (_, _) => null,
);
