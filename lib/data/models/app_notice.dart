/// 공지 하나. (서버 표 `notices`의 한 줄)
class AppNotice {
  const AppNotice({
    required this.id,
    required this.title,
    required this.content,
    required this.startDate,
    this.canSnooze = false,
  });

  factory AppNotice.fromJson(Map<String, dynamic> json) => AppNotice(
    id: json['id'] as int,
    title: json['title'] as String,
    content: json['content'] as String,
    startDate: DateTime.parse(json['start_date'] as String),
    canSnooze: json['snooze_3days'] as bool,
  );

  /// 공지 번호. "확인"을 누른 공지를 기억하는 데 쓴다.
  final int id;
  final String title;
  final String content;

  /// 시작일. 공지사항 목록에 날짜로 보인다.
  final DateTime startDate;

  /// 공지 창에 "3일 동안 보지 않기" 체크 박스를 보일지 (서버 칸 `snooze_3days`, 기본 false)
  final bool canSnooze;
}
