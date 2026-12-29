import 'package:maeum_book/core/define/test_ids.dart';
import 'package:maeum_book/core/extensions/widget_extension.dart';
import 'package:maeum_book/core/theme/app_colors.dart';
import 'package:maeum_book/core/theme/app_dimens.dart';
import 'package:maeum_book/core/widgets/app_text.dart';
import 'package:maeum_book/core/widgets/form/clear_text_button.dart';
import 'package:material_ui/material_ui.dart';

/// 알림 창([AppDialog.notice])을 어떻게 닫았는지
enum NoticeResult {
  /// [확인]을 누름
  confirmed,

  /// "3일 동안 보지 않기" 같은 왼쪽 버튼을 누름
  snoozed,

  /// 버튼을 누르지 않고 닫음 (안드로이드 뒤로 가기)
  dismissed,
}

/// 앱 공통 확인·입력 창.
abstract final class AppDialog {
  /// "정말 할까요?" 확인 창을 띄우고, 확인을 누르면 true를 돌려준다. (취소·바깥 누름은 false)
  ///
  /// ```dart
  /// if (await AppDialog.confirm(context, title: '모두 지울까요?', confirmLabel: '지우기', isDestructive: true)) { ... }
  /// ```
  /// [isDestructive]: 되돌릴 수 없는 작업이면 true. 확인 버튼이 빨간색이 된다.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    String? message,
    String confirmLabel = '확인',
    String cancelLabel = '취소',
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => _AppAlertDialog(
        title: title,
        content: message == null ? null : AppText.body(message, color: AppColors.textSecondary),
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        isDestructive: isDestructive,
        onConfirm: () => Navigator.of(context).pop(true),
      ),
    );
    return result ?? false;
  }

  /// 알림 창: 제목 · 내용 · [확인]. 바깥을 눌러도 닫히지 않는다.
  /// 내용이 길면 창은 적당한 높이까지만 커지고, 내용만 창 안에서 스크롤된다.
  ///
  /// [snoozeLabel]을 주면 확인 왼쪽에 글자 버튼이 하나 더 보인다. (예: '3일 동안 보지 않기')
  /// 결과: 어떻게 닫았는지 [NoticeResult]
  static Future<NoticeResult> notice(
    BuildContext context, {
    required String title,
    required String message,
    String? snoozeLabel,
  }) async {
    final result = await showDialog<NoticeResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _AppAlertDialog(
        title: title,
        titleTestId: TestIds.noticeTitle,
        content: _NoticeMessage(message),
        // 오른쪽 여백을 줄이고 그만큼 글 안쪽에 넣어서, 스크롤 막대가 글자를 가리지 않게 한다.
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24 - _NoticeMessage.scrollbarSpace, 24),
        confirmLabel: '확인',
        confirmTestId: TestIds.noticeConfirm,
        cancelLabel: snoozeLabel,
        cancelTestId: TestIds.noticeSnooze,
        isDestructive: false,
        onConfirm: () => Navigator.of(context).pop(NoticeResult.confirmed),
        onCancel: () => Navigator.of(context).pop(NoticeResult.snoozed),
      ),
    );
    return result ?? NoticeResult.dismissed;
  }

  /// 글자 하나를 입력받는 창. 확인을 누르면 입력한 글자(앞뒤 공백 제거), 취소하면 null.
  ///
  /// ```dart
  /// final name = await AppDialog.prompt(context, title: '종류 추가', hint: '예) 환갑', maxLength: 10);
  /// ```
  static Future<String?> prompt(
    BuildContext context, {
    required String title,
    String initialValue = '',
    String? hint,
    int? maxLength,
    String confirmLabel = '확인',
  }) => showDialog<String>(
    context: context,
    builder: (_) => _PromptDialog(
      title: title,
      initialValue: initialValue,
      hint: hint,
      maxLength: maxLength,
      confirmLabel: confirmLabel,
    ),
  );
}

/// 확인 창 공통 모양 (흰 배경, 둥근 모서리, 취소/확인 버튼). [cancelLabel]이 null이면 확인 버튼만 있다.
class _AppAlertDialog extends StatelessWidget {
  const _AppAlertDialog({
    required this.title,
    required this.content,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.isDestructive,
    required this.onConfirm,
    this.onCancel,
    this.contentPadding,
    this.titleTestId,
    this.confirmTestId = TestIds.dialogConfirm,
    this.cancelTestId = TestIds.dialogCancel,
  });

  final String title;
  final Widget? content;
  final String confirmLabel;
  final String? cancelLabel;
  final bool isDestructive;
  final VoidCallback? onConfirm;

  /// 왼쪽 버튼을 눌렀을 때. 없으면 창만 닫는다.
  final VoidCallback? onCancel;
  final EdgeInsets? contentPadding;
  final String? titleTestId;
  final String confirmTestId;
  final String cancelTestId;

  @override
  Widget build(BuildContext context) {
    final titleText = AppText.title(title);
    final titleTestId = this.titleTestId;
    final cancelLabel = this.cancelLabel;
    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      title: titleTestId == null ? titleText : titleText.testId(titleTestId),
      content: content,
      contentPadding: contentPadding,
      actions: [
        if (cancelLabel != null)
          TextButton(
            onPressed: onCancel ?? () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary, overlayColor: Colors.transparent),
            child: Text(cancelLabel),
          ).testId(cancelTestId),
        FilledButton(
          onPressed: onConfirm,
          style: isDestructive ? FilledButton.styleFrom(backgroundColor: AppColors.error) : null,
          child: Text(confirmLabel),
        ).testId(confirmTestId),
      ],
    );
  }
}

/// 알림 창의 내용. 길면 화면 높이의 40%까지만 커지고, 그 안에서 스크롤된다.
/// 스크롤 막대를 늘 보이게 하려면 컨트롤러가 필요해서 StatefulWidget으로 만들었다.
class _NoticeMessage extends StatefulWidget {
  const _NoticeMessage(this.message);

  final String message;

  /// 글 오른쪽에 스크롤 막대가 들어갈 자리
  static const double scrollbarSpace = 16;

  @override
  State<_NoticeMessage> createState() => _NoticeMessageState();
}

class _NoticeMessageState extends State<_NoticeMessage> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.4),
      child: SizedBox(
        // 글이 짧아도 창 너비가 줄어들지 않게 한다. (휴대폰은 화면에 맞게, 아이패드는 글 너비 400까지)
        width: 400 + _NoticeMessage.scrollbarSpace,
        // 막대는 스크롤할 내용이 있을 때만 나온다. 글이 더 있다는 것을 알 수 있게 사라지지 않게 둔다.
        child: Scrollbar(
          controller: _controller,
          thumbVisibility: true,
          thickness: 4,
          child: SingleChildScrollView(
            controller: _controller,
            padding: const EdgeInsets.only(right: _NoticeMessage.scrollbarSpace),
            child: AppText.body(widget.message, color: AppColors.textSecondary).testId(TestIds.noticeContent),
          ),
        ),
      ),
    );
  }
}

/// 입력 창. 입력칸 컨트롤러를 창이 열려 있는 동안 유지·정리해야 해서 StatefulWidget으로 만들었다.
class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.initialValue,
    required this.hint,
    required this.maxLength,
    required this.confirmLabel,
  });

  final String title;
  final String initialValue;
  final String? hint;
  final int? maxLength;
  final String confirmLabel;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initialValue);
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      // 글자 · 포커스가 바뀌면 확인 버튼(비면 막음)과 지우기 버튼(쓰는 중 + 글자 있을 때)을 다시 그린다.
      listenable: Listenable.merge([_controller, _focusNode]),
      builder: (context, _) => _AppAlertDialog(
        title: widget.title,
        confirmLabel: widget.confirmLabel,
        cancelLabel: '취소',
        isDestructive: false,
        // 비어 있으면 확인 버튼을 막는다.
        onConfirm: _controller.text.trim().isEmpty ? null : _submit,
        content: TextField(
          controller: _controller,
          focusNode: _focusNode,
          autofocus: true,
          maxLength: widget.maxLength,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            hintText: widget.hint,
            counterText: '',
            suffixIcon: _focusNode.hasFocus && _controller.text.isNotEmpty
                ? ClearTextButton(controller: _controller, onCleared: () {})
                : null,
          ),
        ).testId(TestIds.dialogInput),
      ),
    );
  }
}
