import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/data/data.dart';
import 'package:maeum_book/ui/settings/settings_view_model.dart';
import 'package:maeum_book/ui/settings/widgets/excel_export_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

/// 설정 탭.
///
/// - 데이터: 샘플 데이터로 둘러보기(메모리 전용, 앱을 끄면 사라짐), 모든 기록 지우기(확인 창 필수, 되돌릴 수 없음)
/// - 데이터: 엑셀로 내보내기(공유하기 · 내 휴대폰에 저장)
/// - 화면: 화면 모드(시스템 · 라이트 · 다크) 고르기
/// - 아직 만들지 않은 기능(알림 등)은 화면에 두지 않는다. (앱스토어 심사는 "준비 중" 같은 미완성 항목을 반려 사유로 본다)
/// - 앱 정보: 설치된 버전 표시, 누르면 최신 버전 확인 → 업데이트 안내 · 개인정보 처리방침(웹 페이지)
class SettingsView extends BaseView<SettingsViewModel, SettingsState> {
  const SettingsView({super.key});

  @override
  NotifierProvider<SettingsViewModel, SettingsState> get provider => settingsViewModelProvider;

  static void _showError(BuildContext context, Object error) => context.showErrorToast(error, '처리하지 못했어요. 다시 시도해 주세요');

  Future<void> _startSampleTour(BuildContext context, SettingsViewModel viewModel) async {
    final count = await context.withLoading(
      () => viewModel.startSampleTour(onError: (e) => _showError(context, e)),
      message: '샘플을 준비하는 중이에요',
    );
    if (count != null && context.mounted) {
      context.showToast('샘플 기록 $count개로 둘러보는 중이에요. 앱을 끄면 사라져요', type: ToastType.info);
    }
  }

  Future<void> _clearAll(BuildContext context, SettingsViewModel viewModel) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: '모든 기록을 지울까요?',
      message: '보낸 마음과 받은 마음이 모두 지워지고, 되돌릴 수 없어요.',
      confirmLabel: '모두 지우기',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final count = await context.withLoading(
      () => viewModel.clearAll(onError: (e) => _showError(context, e)),
      message: '모든 기록을 지우는 중이에요',
    );
    if (count != null && context.mounted) context.showToast('기록 $count개를 지웠어요', type: ToastType.info);
  }

  /// 엑셀로 내보내기: 파일을 만들고 → "공유하기 / 내 휴대폰에 저장" 창을 띄운다.
  Future<void> _exportExcel(BuildContext context, SettingsViewModel viewModel) async {
    var failed = false;
    // 엑셀 줄 오른쪽에서 스피너가 돌고, 파일을 다 만들 때까지 다른 곳은 눌리지 않는다.
    final file = await context.withLoading(
      style: LoadingStyle.button,
      () => viewModel.prepareExcel(
        onError: (e) {
          failed = true;
          context.showErrorToast(e, '엑셀 파일을 만들지 못했어요. 다시 시도해 주세요');
        },
      ),
    );
    if (!context.mounted || failed) return;
    if (file == null) {
      context.showToast('내보낼 기록이 없어요', type: ToastType.info);
      return;
    }
    await ExcelExportSheet.show(
      context,
      file: file,
      onShare: (origin) => _runExport(context, () => viewModel.shareExcel(file, origin: origin)),
      onSave: () => _runExport(context, () => viewModel.saveExcel(file), doneMessage: '엑셀 파일을 저장했어요'),
    );
  }

  /// 공유 · 저장을 실행한다. 취소하면 조용히 넘어가고, 실패하면 오류 토스트.
  Future<void> _runExport(BuildContext context, Future<bool> Function() action, {String? doneMessage}) async {
    try {
      final done = await action();
      if (done && doneMessage != null && context.mounted) context.showToast(doneMessage);
    } catch (e) {
      if (context.mounted) context.showErrorToast(e, '파일을 내보내지 못했어요. 다시 시도해 주세요');
    }
  }

  /// 앱 정보를 누르면: 최신 버전인지 확인하고, 아니면 업데이트할 곳(지금은 TestFlight)으로 보낸다.
  Future<void> _checkUpdate(BuildContext context, SettingsViewModel viewModel) async {
    final result = await context.withLoading(viewModel.checkUpdate, style: LoadingStyle.button);
    if (result == null || !context.mounted) return;
    switch (result) {
      case AppUpToDate():
        context.showToast('최신 버전을 쓰고 있어요');
      case AppUpdateCheckFailed():
        context.showToast('버전을 확인하지 못했어요. 인터넷 연결을 확인해 주세요', type: ToastType.error);
      case AppUpdateAvailable(:final latestVersion, :final url):
        if (url == null) {
          context.showToast('새 버전 $latestVersion이 나왔어요', type: ToastType.info);
          return;
        }
        final confirmed = await AppDialog.confirm(
          context,
          title: '새 버전이 나왔어요',
          message: '버전 $latestVersion으로 업데이트할 수 있어요.\n업데이트하러 갈까요?',
          confirmLabel: '업데이트',
          cancelLabel: '나중에',
        );
        if (!confirmed) return;
        final opened = await InAppHandoff.run(() => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication));
        if (!opened && context.mounted) {
          context.showToast('업데이트 화면을 열지 못했어요', type: ToastType.error);
        }
    }
  }

  static IconData _themeModeIcon(ThemeMode mode) => switch (mode) {
    ThemeMode.system => Icons.brightness_auto_outlined,
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
  };

  /// 화면 모드 고르기: 시스템(기기 설정 따라가기) · 라이트 · 다크. 고르면 바로 바뀌고 기기에 저장된다.
  Future<void> _pickThemeMode(BuildContext context, WidgetRef ref, ThemeMode current) async {
    final picked = await AppChoiceSheet.show<ThemeMode>(
      context,
      title: '화면 모드',
      values: const [ThemeMode.system, ThemeMode.light, ThemeMode.dark],
      selected: current,
      labelOf: (mode) => mode.label,
      iconOf: _themeModeIcon,
      descriptionOf: (mode) => mode == ThemeMode.system ? '휴대폰이 다크 모드면 앱도 어둡게 바뀌어요' : null,
      testIdOf: (mode) => '${TestIds.themeModeOption}_${mode.name}',
    );
    if (picked != null) await ref.read(themeModeProvider.notifier).set(picked);
  }

  @override
  Widget buildView(BuildContext context, WidgetRef ref, SettingsState state, SettingsViewModel viewModel) {
    final sampleMode = ref.watch(sampleModeProvider);
    final themeMode = ref.watch(themeModeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          const _SectionLabel('계정'),
          const _AccountCard(),
          const _SectionLabel('기록 설정'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.category_outlined),
              title: const Text('경조사 종류 관리'),
              subtitle: const Text('환갑·졸업처럼 필요한 종류를 추가하거나 지워요'),
              trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
              onTap: () => context.pushOnce(AppRoutes.eventTypes),
            ).testId(TestIds.settingsEventTypes),
          ),
          const _SectionLabel('화면'),
          Card(
            child: ListTile(
              leading: Icon(_themeModeIcon(themeMode)),
              title: const Text('화면 모드'),
              subtitle: Text(themeMode.label),
              trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
              onTap: () => _pickThemeMode(context, ref, themeMode),
            ).testId(TestIds.settingsThemeMode),
          ),
          const _SectionLabel('데이터'),
          Card(
            child: Column(
              children: [
                // 엑셀로 내보내기: 지금 보이는 장부(샘플 중이면 샘플)로 파일을 만든다. 기획안 docs/EXCEL_EXPORT_PLAN.md
                ListTile(
                  leading: const Icon(Icons.table_view_outlined),
                  title: const Text('엑셀로 내보내기'),
                  subtitle: Text(sampleMode ? '샘플 기록으로 엑셀 파일을 만들어요' : '기록을 엑셀 파일로 꺼내요'),
                  trailing: state.isExporting
                      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : null,
                  onTap: () => _exportExcel(context, viewModel),
                ).testId(TestIds.settingsExcelExport),
                const Divider(indent: AppSpacing.screen, endIndent: AppSpacing.screen),
                // 샘플은 메모리에만 둔다: 기기 DB · 서버에 쓰지 않고, 끝내거나 앱을 끄면 사라진다.
                if (sampleMode)
                  ListTile(
                    leading: const Icon(Icons.close_rounded),
                    title: const Text('샘플 둘러보기 끝내기'),
                    subtitle: const Text('샘플을 지우고 내 기록으로 돌아가요'),
                    onTap: viewModel.endSampleTour,
                  ).testId(TestIds.settingsSeed)
                else ...[
                  ListTile(
                    leading: const Icon(Icons.auto_awesome_outlined),
                    title: const Text('샘플 데이터로 둘러보기'),
                    subtitle: const Text('내 기록과 섞이지 않고, 앱을 끄면 사라져요'),
                    onTap: () => _startSampleTour(context, viewModel),
                  ).testId(TestIds.settingsSeed),
                  const Divider(indent: AppSpacing.screen, endIndent: AppSpacing.screen),
                  // 샘플 중에는 숨긴다. (샘플만 지우는데 "모든 기록"이 지워지는 줄 알고 놀라지 않게)
                  ListTile(
                    leading: Icon(Icons.delete_sweep_outlined, color: AppColors.error),
                    title: AppText.body('모든 기록 지우기', color: AppColors.error),
                    onTap: () => _clearAll(context, viewModel),
                  ).testId(TestIds.settingsClear),
                ],
              ],
            ),
          ),
          // 알림 등 새 기능은 실제로 동작할 때 이 자리에 섹션을 더한다. (미완성 항목은 두지 않음)
          const _SectionLabel('정보'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.campaign_outlined),
                  title: const Text('공지사항'),
                  trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
                  onTap: () => context.pushOnce(AppRoutes.notices),
                ).testId(TestIds.settingsNotices),
                const Divider(indent: AppSpacing.screen, endIndent: AppSpacing.screen),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('앱 정보'),
                  subtitle: Text(state.appVersion == null ? '버전 확인 중' : '버전 ${state.appVersion}'),
                  trailing: state.isCheckingUpdate
                      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
                  onTap: () => _checkUpdate(context, viewModel),
                ).testId(TestIds.settingsAppInfo),
                const Divider(indent: AppSpacing.screen, endIndent: AppSpacing.screen),
                // 스토어 규정: 개인정보 처리방침은 스토어 등록 정보와 **앱 안**에서 모두 쉽게 볼 수 있어야 한다.
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('개인정보 처리방침'),
                  trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
                  // 앱 안에 들어 있는 글을 보여 준다. (인터넷 없이도) 웹 페이지는 그 화면 오른쪽 위에서
                  onTap: () => context.pushOnce(AppRoutes.privacyPolicy),
                ).testId(TestIds.settingsPrivacyPolicy),
                const Divider(indent: AppSpacing.screen, endIndent: AppSpacing.screen),
                // 앱에 쓴 패키지 · 글꼴의 저작권 안내. 대부분 "배포할 때 라이선스를 함께 넣을 것"이 조건이다.
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('오픈소스 라이선스'),
                  trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: AppDefine.appName,
                    applicationVersion: state.appVersion,
                  ),
                ).testId(TestIds.settingsLicenses),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 계정 카드. 로그인 상태(currentUserProvider)가 바뀌면 자동으로 다시 그려진다.
///
/// - 로그인 전: [로그인] → 로그인 화면
/// - 로그인 후: 이름 · 로그인 방법, [로그아웃], [회원 탈퇴]
class _AccountCard extends ConsumerWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    if (user == null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.person_outline),
          title: const Text('로그인'),
          subtitle: const Text('비회원으로 쓰는 중이에요. 로그인해도 기록은 그대로예요'),
          trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          onTap: () => context.pushOnce(AppRoutes.login),
        ).testId(TestIds.settingsAccount),
      );
    }
    // 로그인했으면 프로필 줄 하나만. 누르면 내 계정 화면(로그인 방법 연결 · 로그아웃 · 회원 탈퇴)
    return Card(
      child: ListTile(
        leading: const Icon(Icons.account_circle_outlined),
        title: Text(user.name ?? '마음장부 사용자'),
        subtitle: Text('${user.providerLabel} 계정으로 가입'),
        trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
        onTap: () => context.pushOnce(AppRoutes.profile),
      ).testId(TestIds.settingsAccount),
    );
  }
}

/// 카드 묶음 위의 작은 제목
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      AppText.caption(text).paddingOnly(left: AppSpacing.xs, top: AppSpacing.md, bottom: AppSpacing.sm);
}
