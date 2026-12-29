import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/data/data.dart';
import 'package:maeum_book/ui/update/update_gate_view_model.dart';
import 'package:url_launcher/url_launcher.dart';

/// 앱 전체를 감싸서, 필요하면 **업데이트 안내**를 모든 화면 위에 띄운다. (app.dart의 builder에서 한 번만 쓴다)
///
/// | 종류 | 언제 | 모양 |
/// |---|---|---|
/// | 강제 | 설치된 버전 < `minVersion` | 닫을 수 없음. "업데이트" 버튼만 있고 뒤의 앱은 누를 수 없다 |
/// | 권장 | 설치된 버전 < `recommendVersion` | "나중에"로 닫을 수 있음. 같은 버전으로는 한 번만 뜬다 |
///
/// 앱을 켤 때 확인하고, 앱으로 돌아올 때는 30분에 한 번만 다시 확인한다. 인터넷이 없으면 띄우지 않는다.
class UpdateGate extends ConsumerStatefulWidget {
  const UpdateGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends ConsumerState<UpdateGate> {
  late final AppLifecycleListener _lifecycle;

  UpdateGateViewModel get _viewModel => ref.read(updateGateViewModelProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => _viewModel.check());
    // 첫 화면을 그린 뒤에 확인한다. (provider를 build 중에 바꾸지 않도록)
    WidgetsBinding.instance.addPostFrameCallback((_) => _viewModel.check(ignoreInterval: true));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _openStore(String url) =>
      InAppHandoff.run(() => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)).catchError((_) => false);

  @override
  Widget build(BuildContext context) {
    final prompt = ref.watch(updateGateViewModelProvider);
    // 안내가 없을 때도 Stack 모양을 그대로 둔다. (모양이 바뀌면 아래 화면들이 처음부터 다시 만들어진다)
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (prompt != null)
          Positioned.fill(
            child: _UpdatePromptView(
              prompt: prompt,
              onUpdate: prompt.url == null ? null : () => _openStore(prompt.url!),
              onLater: prompt.isRequired ? null : _viewModel.later,
            ),
          ),
      ],
    );
  }
}

/// 어두운 배경 + 가운데 안내 상자. 배경을 눌러도 닫히지 않는다.
class _UpdatePromptView extends StatelessWidget {
  const _UpdatePromptView({required this.prompt, required this.onUpdate, required this.onLater});

  final AppUpdatePrompt prompt;
  final VoidCallback? onUpdate;
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) {
    final title = prompt.isRequired ? '업데이트가 필요해요' : '새 버전이 나왔어요';
    final message = switch ((prompt.isRequired, onUpdate == null)) {
      (true, false) => '마음장부를 계속 쓰려면 최신 버전으로 업데이트해 주세요.\n기록은 그대로 남아 있어요.',
      (true, true) => '마음장부를 계속 쓰려면 스토어에서 최신 버전으로 업데이트해 주세요.\n기록은 그대로 남아 있어요.',
      (false, _) => '버전 ${prompt.version}으로 업데이트할 수 있어요.\n지금 업데이트할까요?',
    };
    return Stack(
      children: [
        ModalBarrier(dismissible: false, color: AppColors.loadingDim),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText.title(title),
                    const SizedBox(height: AppSpacing.sm),
                    AppText.body(message, color: AppColors.textSecondary),
                    const SizedBox(height: AppSpacing.lg),
                    if (onUpdate != null)
                      FilledButton(onPressed: onUpdate, child: const Text('업데이트')).testId(TestIds.updateGo),
                    if (onLater != null)
                      TextButton(
                        onPressed: onLater,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          overlayColor: Colors.transparent,
                        ),
                        child: const Text('나중에'),
                      ).testId(TestIds.updateLater),
                  ],
                ),
              ),
            ),
          ),
        ).testId(TestIds.updatePrompt),
      ],
    );
  }
}
