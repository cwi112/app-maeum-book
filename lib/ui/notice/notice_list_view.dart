import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/data/data.dart';
import 'package:maeum_book/ui/notice/notice_list_view_model.dart';

/// 설정 → 공지사항. 경로 `/settings/notices`
///
/// 기간이 끝난 공지까지 최신순으로 보여 준다. 제목을 누르면 그 자리에서 내용이 펼쳐진다.
class NoticeListView extends BaseAsyncView<NoticeListViewModel, List<AppNotice>> {
  const NoticeListView({super.key});

  @override
  AsyncNotifierProvider<NoticeListViewModel, List<AppNotice>> get provider => noticeListViewModelProvider;

  /// 불러오는 중 · 오류 · 목록 모두 같은 앱바를 쓴다. (어느 상태에서든 뒤로 갈 수 있게)
  Widget _scaffold(Widget body) => Scaffold(
    appBar: AppBar(title: const Text('공지사항')),
    body: body,
  );

  @override
  Widget buildLoading(BuildContext context) => _scaffold(super.buildLoading(context));

  @override
  Widget buildError(BuildContext context, Object error, VoidCallback retry) => _scaffold(
    EmptyView(
      icon: Icons.wifi_off_rounded,
      title: '공지를 불러오지 못했어요',
      message: '인터넷 연결을 확인해 주세요',
      actionLabel: '다시 시도',
      onAction: retry,
    ),
  );

  @override
  Widget buildView(BuildContext context, WidgetRef ref, List<AppNotice> notices, NoticeListViewModel viewModel) {
    if (notices.isEmpty) {
      return _scaffold(const EmptyView(icon: Icons.campaign_outlined, title: '아직 공지가 없어요'));
    }
    return _scaffold(
      ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          Card(
            child: Column(
              children: [
                for (final (index, notice) in notices.indexed) ...[
                  if (index > 0) const Divider(indent: AppSpacing.screen, endIndent: AppSpacing.screen),
                  _NoticeTile(notice),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 공지 한 줄: 제목 · 날짜. 누르면 아래로 내용이 펼쳐진다.
class _NoticeTile extends StatelessWidget {
  const _NoticeTile(this.notice);

  final AppNotice notice;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      // 펼쳤을 때 위아래에 생기는 기본 선을 없앤다. (줄 사이 선은 목록에서 그린다)
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: AppColors.textHint,
      collapsedIconColor: AppColors.textHint,
      tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.xs),
      childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.screen),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: AppText.subtitle(notice.title),
      subtitle: AppText.caption(notice.startDate.toKoreanFullDate),
      children: [AppText.body(notice.content, color: AppColors.textSecondary)],
    ).testId(TestIds.noticeItem(notice.id));
  }
}
