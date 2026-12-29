import 'dart:async';

import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/ui/notice/notice_view_model.dart';
import 'package:maeum_book/ui/update/update_gate_view_model.dart';

/// 메인 화면(하단 탭)을 감싸서, 공지가 있으면 **제목 · 내용 · [확인]** 창을 띄운다.
///
/// - 앱을 켤 때 확인하고, 앱으로 돌아올 때는 30분에 한 번만 다시 확인한다.
/// - 메인 화면이 보일 때만 띄운다. 기록 입력 등 다른 화면을 쓰는 중이면 메인 화면으로 돌아왔을 때 띄운다.
/// - 업데이트 안내가 떠 있으면 그 창이 닫힌 뒤에 띄운다.
class NoticeGate extends ConsumerStatefulWidget {
  const NoticeGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NoticeGate> createState() => _NoticeGateState();
}

class _NoticeGateState extends ConsumerState<NoticeGate> {
  late final AppLifecycleListener _lifecycle;
  bool _isShowing = false;

  /// 메인 화면이 맨 위에 보이는지 (다른 화면 · 창이 위에 있으면 false)
  bool _isOnTop = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    // 첫 화면을 그린 뒤에 확인한다. (provider를 build 중에 바꾸지 않도록)
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 위에 있던 화면이 닫혀 메인 화면이 다시 보이면 불린다. → 그동안 미뤄 둔 공지를 띄운다.
    _isOnTop = ModalRoute.isCurrentOf(context) ?? true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showIfReady());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _check() {
    if (mounted) unawaited(ref.read(noticeViewModelProvider.notifier).check());
  }

  Future<void> _showIfReady() async {
    if (!mounted || _isShowing || !_isOnTop) return;
    final notice = ref.read(noticeViewModelProvider);
    if (notice == null || ref.read(updateGateViewModelProvider) != null) return;

    _isShowing = true;
    final viewModel = ref.read(noticeViewModelProvider.notifier);
    final result = await AppDialog.notice(
      context,
      title: notice.title,
      message: notice.content,
      checkLabel: notice.canSnooze ? '3일 동안 보지 않기' : null,
    );
    _isShowing = false;
    await viewModel.close(notice, confirmed: result.confirmed, snooze: result.checked);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(noticeViewModelProvider, (_, _) => _showIfReady());
    ref.listen(updateGateViewModelProvider, (_, _) => _showIfReady());
    return widget.child;
  }
}
