/// 메인 화면에 띄우는 공지 하나. (서버 표 `notices`의 한 줄)
class AppNotice {
  const AppNotice({required this.id, required this.title, required this.content});

  factory AppNotice.fromJson(Map<String, dynamic> json) =>
      AppNotice(id: json['id'] as int, title: json['title'] as String, content: json['content'] as String);

  /// 공지 번호. "확인"을 누른 공지를 기억하는 데 쓴다.
  final int id;
  final String title;
  final String content;
}
