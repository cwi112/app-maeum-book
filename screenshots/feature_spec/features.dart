// 기능별 기획(글)과 화면 상태 목록. capture.dart가 상태마다 화면을 찍고, 글은 HTML에 그대로 들어간다.
//
// 앱의 화면 · 문구 · 규칙을 바꾸면 여기 글도 같이 고치고 다시 만든다:  fvm dart run tool/build_feature_spec.dart
import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maeum_book/core/core.dart';
import 'package:maeum_book/data/data.dart';
import 'package:maeum_book/ui/ledger/ledger.dart';

import 'env.dart';

const _android = TargetPlatform.android;
const _wedding = '우리 결혼식';

final specFeatures = <SpecFeature>[
  _login,
  _notice,
  _update,
  _sent,
  _entry,
  _event,
  _photo,
  _stats,
  _excel,
  _settings,
  _account,
  _common,
];

// ── 자주 쓰는 준비 ─────────────────────────────

/// 결혼식 행사를 찾아 둔다. [photos]장의 사진도 넣는다.
Future<void> Function(SpecEnv) _findWedding({int photos = 0, int linked = 3}) => (env) async {
  env.target = await env.eventId(_wedding);
  if (photos > 0) await env.addPhotos(env.target, photos, linked: linked);
};

String _openEvent(SpecEnv env) => AppRoutes.eventDetail(env.target);

/// 회원의 저장 요청을 붙잡아 "저장 중"에 멈춘다.
void _holdServer(SpecEnv env) => env.server.hold = Completer<void>();

/// 기록 입력 화면의 필수 칸을 채운다.
Future<void> _fillEntry(SpecEnv env) async {
  await env.tapText('결혼');
  await env.type(TestIds.formPersonName, '김민준');
  await env.tapText('+10만');
}

AppNotice _noticeOf(int id, String title, String content, {bool canSnooze = false, int daysAgo = 0}) => AppNotice(
  id: id,
  title: title,
  content: content,
  startDate: DateTime.now().dateOnly.subtract(Duration(days: daysAgo)),
  canSnooze: canSnooze,
);

final _inspection = _noticeOf(1, '서버 점검 안내', '1월 5일 새벽 2시부터 4시까지 서버를 점검해요.\n점검하는 동안에는 로그인과 저장이 되지 않아요.');
final _excelNews = _noticeOf(
  2,
  '엑셀로 내보내기가 생겼어요',
  '설정 › 데이터에서 장부를 엑셀 파일로 꺼내 보세요.\n카톡이나 메일로 바로 보낼 수 있어요.',
  canSnooze: true,
  daysAgo: 6,
);
final _photoNews = _noticeOf(3, '화환 사진을 남겨 보세요', '행사 안에 화환 · 꽃 사진을 30장까지 넣을 수 있어요.', daysAgo: 14);

final _longText = [
  '마음장부를 이용해 주셔서 고맙습니다. 바뀐 내용을 알려 드려요.',
  for (final (i, line) in const [
    '공지가 여러 개면 하나씩 차례로 보여 드려요.',
    '3일 동안 보지 않기를 누르면 3일 뒤에 다시 보여 드려요.',
    '지난 공지는 설정 › 공지사항에서 다시 볼 수 있어요.',
    '엑셀 파일에 사람별 합계 시트가 들어 있어요.',
    '행사마다 화환 사진을 30장까지 넣을 수 있어요.',
    '이름과 메모로 기록을 찾을 수 있어요.',
    '기간과 경조사 종류로 걸러 볼 수 있어요.',
    '화면 모드를 다크로 바꿀 수 있어요.',
  ].indexed)
    '${i + 1}. $line',
  '불편한 점이 있으면 언제든 알려 주세요.',
].join('\n\n');

// ── 1. 시작 · 로그인 ────────────────────────────

final _login = SpecFeature(
  'login',
  '시작 · 로그인',
  purpose: '로그인하지 않아도 바로 쓸 수 있고, 로그인하면 기록과 사진을 서버에 보관해 휴대폰을 바꿔도 이어서 쓴다.',
  entry: '앱을 처음 켰을 때 · 설정 › 계정 › 로그인',
  flow: const ['시작 화면', '카카오 · Apple 로그인', '이 기기의 기록이 있으면 옮길지 묻기', '보내요 탭'],
  rules: const [
    '[로그인 없이 시작하기]를 고르면 다음 실행부터 시작 화면을 건너뛴다.',
    'Apple 로그인 버튼은 아이폰에서만 보인다.',
    '로그인 창을 스스로 닫으면 취소로 보고 아무 안내도 띄우지 않는다.',
    '[나중에]를 고르거나 옮기기에 실패하면 이 기기의 기록은 그대로 두고, 다음 로그인 때 다시 묻는다.',
  ],
  design: const [
    '로그인 버튼 색 · 로고 · 글자는 카카오와 Apple의 디자인 지침을 따른다. 높이는 둘 다 52, 모서리는 12.',
    '로그인 없이 시작하기는 밑줄 글씨로 두어 버튼보다 약하게 보이게 한다.',
  ],
  tables: const [
    SpecTable(
      '로그인에 실패했을 때 문구',
      ['원인', '안내 띠 문구'],
      [
        ['인터넷 끊김', '인터넷 연결을 확인하고 다시 시도해 주세요'],
        ['로그인 만료', '로그인이 만료됐어요. 다시 로그인해 주세요'],
        ['로그인 방법이 꺼져 있음', '지금은 이 방법으로 로그인할 수 없어요'],
        ['짧은 시간에 여러 번 시도', '요청이 많아요. 잠시 후 다시 시도해 주세요'],
        ['이용 제한', '이용이 제한된 계정이에요'],
        ['그 밖의 오류', '로그인하지 못했어요. 잠시 후 다시 시도해 주세요'],
        ['사용자가 창을 닫음', '(안내 없음)'],
      ],
    ),
  ],
  groups: [
    const SpecGroup('시작 화면', [
      SpecState('start_ios', '아이폰', when: '앱을 처음 켰을 때', data: SpecData.none, start: true),
      SpecState(
        'start_android',
        '안드로이드',
        when: '앱을 처음 켰을 때',
        points: ['Apple 로그인 버튼이 없다.'],
        data: SpecData.none,
        start: true,
        platform: _android,
      ),
      SpecState('start_dark', '다크', when: '화면 모드가 다크일 때', data: SpecData.none, start: true, dark: true),
    ]),
    SpecGroup('로그인하는 동안', [
      SpecState(
        'loading',
        '로그인 중',
        when: '로그인 버튼을 누른 뒤',
        points: const ['누른 버튼에서 동그라미가 돌고, 다른 버튼은 흐려지며 눌리지 않는다.'],
        data: SpecData.none,
        start: true,
        act: (env) async {
          env.auth.hold = Completer<void>();
          await env.tap(TestIds.loginKakao);
        },
      ),
      SpecState(
        'failed',
        '로그인 실패',
        when: '인터넷이 끊겼거나 로그인이 거절됐을 때',
        points: const ['화면은 그대로 두고 원인에 맞는 문구를 띄운다.'],
        data: SpecData.none,
        start: true,
        act: (env) async {
          env.auth.failNext = AuthFailureType.network;
          await env.tap(TestIds.loginKakao);
        },
      ),
      SpecState(
        'expired',
        '로그인 만료',
        when: '쓰는 중에 로그인이 풀렸을 때',
        points: const ['다른 기기에서 탈퇴했거나 오래 쓰지 않은 경우. 시작 화면으로 보낸다.'],
        data: SpecData.none,
        member: true,
        start: true,
        act: (env) async {
          env.auth.expireSession();
          await env.settle();
        },
      ),
    ]),
    SpecGroup('설정에서 연 로그인', [
      SpecState(
        'from_settings',
        '설정에서 열기',
        when: '비회원이 설정 › 로그인을 눌렀을 때',
        points: const ['위에 뒤로 가기가 있고, 로그인 없이 시작하기 대신 안내 글이 나온다.'],
        tab: TestIds.tabSettings,
        push: (_) => AppRoutes.login,
      ),
      SpecState(
        'import_move',
        '기록 옮기기',
        when: '이 기기에 기록이 있고 계정은 비어 있을 때',
        points: const ['[나중에]를 누르면 옮기지 않고 로그인만 한다.'],
        push: (_) => AppRoutes.login,
        act: (env) => env.tap(TestIds.loginKakao),
      ),
      SpecState(
        'import_merge',
        '기록 합치기',
        when: '이 기기와 계정에 모두 기록이 있을 때',
        points: const ['덮어쓰지 않고 합친다. 버튼 글자도 [합치기]로 바뀐다.'],
        push: (_) => AppRoutes.login,
        act: (env) async {
          await env.copyToServer(env.guestDb, maxEntries: 12);
          await env.tap(TestIds.loginKakao);
        },
      ),
      SpecState(
        'import_done',
        '옮기기 완료',
        when: '[옮기기]를 눌러 모두 옮긴 뒤',
        points: const ['로그인 화면이 닫히고 옮긴 건수를 알려 준다.'],
        tab: TestIds.tabSettings,
        push: (_) => AppRoutes.login,
        act: (env) async {
          await env.tap(TestIds.loginKakao);
          await env.tap(TestIds.dialogConfirm);
        },
      ),
    ]),
  ],
);

// ── 2. 공지 ────────────────────────────────

final _notice = SpecFeature(
  'notice',
  '공지',
  purpose: '앱을 다시 배포하지 않고 서버 표에 한 줄을 넣어 모든 사용자에게 소식을 알린다.',
  entry: '메인 화면에 창으로 뜸 · 설정 › 정보 › 공지사항',
  flow: const ['앱을 켜면 공지 확인', '띄울 공지를 최신순으로 최대 3개 고르기', '하나씩 차례로 띄우기', '확인 · 숨김을 기기에 기억'],
  rules: const [
    '앱을 켤 때 확인하고, 다른 앱에 갔다 돌아올 때는 30분에 한 번만 다시 확인한다.',
    '로그인하지 않은 사람에게도 보인다. 시작 화면에서는 뜨지 않고 메인 화면에 들어간 뒤 뜬다.',
    '업데이트 안내 창이 있으면 그 창이 먼저다.',
    '마지막 날은 꼭 적어야 한다. 지나면 창은 뜨지 않고 목록에만 남는다.',
    '인터넷이 없으면 창을 띄우지 않는다. 앱은 그대로 쓸 수 있다.',
    '무엇을 확인했고 숨겼는지는 서버가 아니라 이 기기에만 저장한다.',
  ],
  design: const [
    '다른 확인 창과 같은 모양이다. 강조 버튼 [확인]은 오른쪽, [3일 동안 보지 않기]는 그 왼쪽에 흐린 글자로 둔다.',
    '내용은 화면 높이의 40%까지만 커지고, 넘치면 안에서 스크롤한다.',
    '제목 40자 · 내용 1000자까지. 줄 바꿈은 적은 대로 보인다.',
  ],
  tables: const [
    SpecTable(
      '어디에 보이나',
      ['is_active (게시)', 'is_test (테스트용)', '마지막 날', '창', '목록'],
      [
        ['false', '상관없음', '상관없음', '안 뜸', '안 보임'],
        ['true', 'true', '안 지남', '테스트 앱만', '테스트 앱만'],
        ['true', 'false', '안 지남', '모두에게 뜸', '모두에게 보임'],
        ['true', 'false', '지남', '안 뜸', '모두에게 보임'],
      ],
    ),
    SpecTable(
      '버튼을 누르면',
      ['snooze_3days', '[확인]', '[3일 동안 보지 않기]'],
      [
        ['false', '다시 뜨지 않음', '(버튼 없음)'],
        ['true', '앱을 껐다 켜면 다시 뜸', '3일 뒤에 다시 뜸'],
      ],
    ),
  ],
  groups: [
    SpecGroup('공지 창 · 1건', [
      SpecState(
        'single',
        '기본 공지',
        when: '공지 1건 · snooze_3days = false',
        points: const ['버튼은 [확인] 하나. 누르면 다시 뜨지 않는다.'],
        before: (env) async => env.notices.notice = _inspection,
      ),
      SpecState(
        'snooze',
        '3일 동안 보지 않기',
        when: '공지 1건 · snooze_3days = true',
        points: const ['버튼이 두 개. [확인]만 누르면 앱을 다시 켤 때 또 뜬다.'],
        before: (env) async => env.notices.notice = _excelNews,
      ),
      SpecState(
        'single_dark',
        '다크',
        when: '화면 모드가 다크일 때',
        dark: true,
        before: (env) async => env.notices.notice = _excelNews,
      ),
    ]),
    SpecGroup('공지 창 · 내용이 길 때', [
      SpecState(
        'long_top',
        '처음 열었을 때',
        when: '내용이 화면 높이의 40%를 넘을 때',
        points: const ['창이 더 커지지 않는다. 제목과 버튼은 늘 보인다.'],
        before: (env) async => env.notices.notice = _noticeOf(9, '마음장부가 이렇게 바뀌었어요', _longText, canSnooze: true),
      ),
      SpecState(
        'long_scrolled',
        '스크롤하는 중',
        when: '내용을 위로 밀었을 때',
        points: const ['내용만 움직이고, 오른쪽에 스크롤 막대가 보인다.'],
        before: (env) async => env.notices.notice = _noticeOf(9, '마음장부가 이렇게 바뀌었어요', _longText, canSnooze: true),
        act: (env) async {
          await env.tester.drag(find.bySemanticsIdentifier(TestIds.noticeContent), const Offset(0, -220));
          await env.tester.pump(const Duration(milliseconds: 100));
        },
      ),
    ]),
    SpecGroup('공지 창 · 여러 건', [
      SpecState(
        'queue_1',
        '첫 번째',
        when: '띄울 공지가 3건일 때',
        points: const ['나중에 넣은 공지부터 한 번에 하나만 보인다.'],
        before: (env) async => env.notices.popups = [_photoNews, _excelNews, _inspection],
      ),
      SpecState(
        'queue_2',
        '두 번째',
        when: '첫 번째 창을 닫은 뒤',
        points: const ['버튼은 공지마다 따로 정해진다. 이 공지에만 3일 동안 보지 않기가 있다.'],
        before: (env) async => env.notices.popups = [_photoNews, _excelNews, _inspection],
        act: (env) => env.tap(TestIds.noticeConfirm),
      ),
      SpecState(
        'queue_3',
        '세 번째',
        when: '두 번째 창을 닫은 뒤',
        points: const ['한 번에 3개까지만 뜬다. 확인했거나 숨긴 공지는 건너뛴다.'],
        before: (env) async => env.notices.popups = [_photoNews, _excelNews, _inspection],
        act: (env) async {
          await env.tap(TestIds.noticeConfirm);
          await env.tap(TestIds.noticeSnooze);
        },
      ),
    ]),
    SpecGroup('공지사항 목록', [
      SpecState(
        'list',
        '접힌 목록',
        when: '설정 › 공지사항을 눌렀을 때',
        points: const ['시작일이 최신인 순서로 50개까지. 기간이 끝난 공지도 보인다.'],
        before: (env) async => env.notices.all = [_inspection, _excelNews, _photoNews],
        push: (_) => AppRoutes.notices,
      ),
      SpecState(
        'list_open',
        '펼친 공지',
        when: '제목을 눌렀을 때',
        points: const ['다시 누르면 접힌다.'],
        before: (env) async => env.notices.all = [_inspection, _excelNews, _photoNews],
        push: (_) => AppRoutes.notices,
        act: (env) => env.tap(TestIds.noticeItem(1)),
      ),
      SpecState(
        'list_loading',
        '불러오는 중',
        when: '목록을 서버에서 읽는 동안',
        before: (env) async => env.notices.hold = Completer<void>(),
        push: (_) => AppRoutes.notices,
      ),
      SpecState('list_empty', '공지 없음', when: '게시한 공지가 하나도 없을 때', push: (_) => AppRoutes.notices),
      SpecState(
        'list_failed',
        '불러오기 실패',
        when: '인터넷이 끊겼을 때',
        points: const ['[다시 시도]를 누르면 다시 읽는다.'],
        before: (env) async => env.notices.offline = true,
        push: (_) => AppRoutes.notices,
      ),
    ]),
  ],
);

// ── 3. 업데이트 안내 ───────────────────────────

const _storeUrl = 'https://apps.apple.com/app/id0000000000';

final _update = SpecFeature(
  'update',
  '업데이트 안내',
  purpose: '옛 버전을 쓰는 사람에게 업데이트를 권하거나, 꼭 필요할 때는 업데이트해야만 쓰게 한다.',
  entry: '앱을 켤 때 창으로 뜸 · 설정 › 정보 › 앱 정보',
  flow: const ['앱을 켜면 버전 정보 확인', '설치된 버전과 비교', '강제 또는 권장 창', '스토어로 이동'],
  rules: const [
    '앱을 켤 때 확인하고, 앱으로 돌아올 때는 30분에 한 번만 다시 확인한다.',
    '강제와 권장이 모두 해당하면 강제가 먼저다.',
    '권장 창에서 [나중에]를 누른 버전으로는 다시 띄우지 않는다.',
    '버전을 확인하지 못하면 창을 띄우지 않는다. 앱을 막지 않는다.',
    '이미 뜬 강제 창은 인터넷이 끊겨도 풀리지 않는다.',
  ],
  design: const ['강제 창은 닫는 방법이 없고 뒤 화면도 눌리지 않는다.', '버튼은 너비를 꽉 채워 위아래로 쌓는다.'],
  groups: [
    SpecGroup('앱을 켤 때 뜨는 창', [
      SpecState(
        'required',
        '강제',
        when: '설치된 버전 < 꼭 필요한 버전',
        points: const ['[업데이트]만 있다. 뒤로 가기로도 닫히지 않는다.'],
        before: (env) async =>
            env.updates.prompt = const AppUpdatePrompt(isRequired: true, version: '1.3.0', url: _storeUrl),
      ),
      SpecState(
        'required_no_url',
        '강제 · 스토어 주소 없음',
        when: '스토어 주소를 아직 넣지 않았을 때',
        points: const ['버튼 없이 스토어에서 업데이트하라고 글로 알려 준다.'],
        before: (env) async => env.updates.prompt = const AppUpdatePrompt(isRequired: true, version: '1.3.0'),
      ),
      SpecState(
        'recommended',
        '권장',
        when: '설치된 버전 < 권하는 버전',
        points: const ['[나중에]를 누르면 닫히고 바로 쓸 수 있다.'],
        before: (env) async =>
            env.updates.prompt = const AppUpdatePrompt(isRequired: false, version: '1.3.0', url: _storeUrl),
      ),
      SpecState(
        'recommended_dark',
        '권장 · 다크',
        when: '화면 모드가 다크일 때',
        dark: true,
        before: (env) async =>
            env.updates.prompt = const AppUpdatePrompt(isRequired: false, version: '1.3.0', url: _storeUrl),
      ),
    ]),
    SpecGroup('설정에서 직접 확인', [
      SpecState(
        'checking',
        '확인하는 중',
        when: '앱 정보를 누른 뒤',
        tab: TestIds.tabSettings,
        act: (env) async {
          env.updates.hold = Completer<void>();
          await env.tap(TestIds.settingsAppInfo);
        },
      ),
      SpecState(
        'latest',
        '최신 버전',
        when: '이미 최신일 때',
        tab: TestIds.tabSettings,
        act: (env) => env.tap(TestIds.settingsAppInfo),
      ),
      SpecState(
        'available',
        '새 버전 있음',
        when: '스토어에 더 높은 버전이 있을 때',
        tab: TestIds.tabSettings,
        act: (env) async {
          env.updates.result = const AppUpdateAvailable(latestVersion: '1.3.0', url: _storeUrl);
          await env.tap(TestIds.settingsAppInfo);
        },
      ),
      SpecState(
        'check_failed',
        '확인 실패',
        when: '인터넷이 없거나 5초가 지났을 때',
        tab: TestIds.tabSettings,
        act: (env) async {
          env.updates.result = const AppUpdateCheckFailed();
          await env.tap(TestIds.settingsAppInfo);
        },
      ),
    ]),
  ],
);

// ── 4. 보내요 ───────────────────────────────

final _sent = SpecFeature(
  'sent',
  '보내요',
  purpose: '내가 보낸 축의금 · 부조금을 모아 보고, 누구에게 얼마를 보냈는지 바로 찾는다.',
  entry: '하단 탭 › 보내요 (앱을 켜면 처음 보이는 화면)',
  flow: const ['목록과 합계 보기', '검색 · 필터로 찾기', '눌러서 수정하거나 밀어서 삭제', '[보낸 마음 기록]으로 추가'],
  rules: const [
    '최신 날짜순으로 보인다. 기록이 바뀌면 합계와 건수가 바로 바뀐다.',
    '이름 · 메모로 찾는다. 검색하면 합계 · 건수도 결과 기준으로 바뀐다.',
    '필터는 기간(전체 · 올해 · 작년 · 최근 3개월)과 경조사 종류. 조건이 여럿이면 모두 맞는 기록만 남는다.',
    '다른 탭에 다녀와도 검색어와 필터가 남아 있다.',
  ],
  design: const [
    '합계 카드는 스크롤해도 위에 붙어 있고, 목록을 내리면 아래에 옅은 그림자가 생긴다.',
    '기록 버튼은 내리면 동그라미로 접히고, 맨 끝에서는 마지막 기록을 가리지 않게 숨는다.',
    '보낸 마음은 장밋빛, 받은 마음은 청록색으로 구분한다.',
  ],
  groups: [
    SpecGroup('목록', [
      const SpecState('list', '기록 있음', when: '보낸 기록이 1건 이상일 때'),
      const SpecState('empty', '기록 없음', when: '보낸 기록이 하나도 없을 때', points: ['검색창과 필터는 숨긴다.'], data: SpecData.none),
      const SpecState('list_dark', '다크', when: '화면 모드가 다크일 때', dark: true),
      SpecState(
        'scrolled',
        '내리는 중',
        when: '목록을 아래로 내렸을 때',
        points: const ['위쪽에 그림자가 생기고 기록 버튼이 동그라미로 접힌다.'],
        act: (env) => env.scroll(find.byType(LedgerEntryTile).first, 500),
      ),
      SpecState(
        'end',
        '맨 끝',
        when: '목록 끝에 닿았을 때',
        points: const ['기록 버튼이 숨는다. 조금 올리면 다시 나온다.'],
        act: (env) => env.scroll(find.byType(LedgerEntryTile).first, 9000),
      ),
    ]),
    SpecGroup('찾기', [
      SpecState(
        'search',
        '검색 결과',
        when: '검색어를 적었을 때',
        points: const ['합계 이름이 “검색 결과”로 바뀐다.'],
        act: (env) => env.type(TestIds.ledgerSearch(RecordDirection.sent), '동료'),
      ),
      SpecState(
        'filter_sheet',
        '필터 고르기',
        when: '검색창 옆 필터 버튼을 눌렀을 때',
        points: const ['[적용]을 눌러야 목록이 바뀐다. 종류는 다시 누르면 풀린다.'],
        act: (env) async {
          await env.tap(TestIds.ledgerFilter(RecordDirection.sent));
          await env.tapText('올해');
        },
      ),
      SpecState(
        'filtered',
        '필터 적용',
        when: '조건이 하나 이상 걸려 있을 때',
        points: const ['필터 버튼에 점이 생기고, 조건마다 ×로 하나씩 지울 수 있다.'],
        act: (env) async {
          await env.tap(TestIds.ledgerFilter(RecordDirection.sent));
          await env.tapText('올해');
          await env.tapOn(find.widgetWithText(ChoiceChip, '결혼').last);
          await env.tap(TestIds.filterApply);
        },
      ),
      SpecState(
        'no_match',
        '맞는 기록 없음',
        when: '검색 · 필터 결과가 0건일 때',
        points: const ['[조건 초기화]를 누르면 모든 기록이 다시 보인다.'],
        act: (env) => env.type(TestIds.ledgerSearch(RecordDirection.sent), '없는이름'),
      ),
    ]),
    SpecGroup('밀어서 수정 · 삭제', [
      SpecState(
        'swipe',
        '왼쪽으로 밀기',
        when: '기록을 왼쪽으로 밀었을 때',
        points: const ['한 번에 한 줄만 열린다.'],
        act: (env) => env.swipe(find.byType(LedgerEntryTile).first),
      ),
      SpecState(
        'deleted',
        '삭제한 뒤',
        when: '[삭제]를 눌렀을 때',
        points: const ['묻지 않고 바로 지우는 대신 4초 동안 [되돌리기]를 보여 준다.'],
        act: (env) async {
          await env.swipe(find.byType(LedgerEntryTile).first);
          await env.tapText('삭제');
        },
      ),
    ]),
  ],
);

// ── 5. 마음 기록 ─────────────────────────────

final _entry = SpecFeature(
  'entry',
  '마음 기록',
  purpose: '날짜 · 종류 · 이름 · 금액만 고르면 기록이 끝난다. 보낸 마음과 받은 마음을 한 화면에서 적는다.',
  entry: '보내요 › [보낸 마음 기록] · 행사 안 › [받은 마음 기록] · 목록에서 기록을 누르면 수정',
  flow: const ['구분 고르기', '날짜 · 종류 (받은 마음은 행사)', '이름 · 금액', '관계 · 메모 (선택)', '[기록하기]'],
  rules: const [
    '보낸 마음은 날짜 · 종류 · 이름 · 금액이 필수다. 관계 · 메모는 비워도 된다.',
    '받은 마음은 행사를 고른다. 날짜와 종류는 행사의 값을 그대로 쓴다.',
    '종류는 미리 골라 두지 않는다. (장례인데 결혼으로 저장되는 실수를 막기 위해)',
    '금액은 1원부터 1억 원까지. 1억을 넘는 숫자는 입력되지 않는다.',
    '이름 50자 · 메모 200자까지.',
    '오류 문구는 저장을 한 번 누른 뒤부터 보이고, 화면은 빠진 첫 칸으로 이동한다.',
  ],
  design: const [
    '칸 이름 옆에 ‘필수’ · ‘선택’ 꼬리표를 붙인다.',
    '금액은 세 자리마다 쉼표가 찍히고, 빠른 입력 버튼은 누를 때마다 더해진다.',
    '저장 버튼은 화면 아래에 붙어 있어 언제든 누를 수 있다.',
  ],
  groups: [
    SpecGroup('새로 적기 · 보낸 마음', [
      SpecState(
        'sent_new',
        '빈 화면',
        when: '[보낸 마음 기록]을 눌렀을 때',
        points: const ['날짜는 오늘로 채워져 있다. (화면 전체를 펼친 모습)'],
        height: 1152,
        push: (_) => AppRoutes.entryNew(RecordDirection.sent),
      ),
      SpecState(
        'sent_filled',
        '다 채움',
        when: '필수 칸을 모두 적었을 때',
        points: const ['적고 있는 칸에는 한 번에 지우는 ⓧ가 보인다.'],
        height: 1152,
        push: (_) => AppRoutes.entryNew(RecordDirection.sent),
        act: (env) async {
          await _fillEntry(env);
          await env.tapText('친구');
          await env.type(TestIds.formMemo, '대학 동기 결혼식');
        },
      ),
      SpecState(
        'sent_errors',
        '빠진 칸 있음',
        when: '필수 칸을 비우고 저장했을 때',
        points: const ['칸 아래에 이유가 빨간 글자로 나온다. 화면은 닫히지 않는다.'],
        height: 1240,
        push: (_) => AppRoutes.entryNew(RecordDirection.sent),
        act: (env) => env.tap(TestIds.formSave),
      ),
    ]),
    SpecGroup('새로 적기 · 받은 마음', [
      SpecState(
        'received_event',
        '행사가 있을 때',
        when: '행사 안에서 [받은 마음 기록]을 눌렀을 때',
        points: const ['그 행사가 이미 골라져 있다. 날짜 · 종류 칸은 없다.'],
        height: 1152,
        before: (env) async => env.target = await env.eventId('동생 결혼식 (혼주)'),
        push: (env) => AppRoutes.entryNewForEvent(env.target),
      ),
      SpecState(
        'received_no_event',
        '행사가 없을 때',
        when: '만든 행사가 하나도 없을 때',
        points: const ['[새 행사 만들기]로 바로 만들고 돌아올 수 있다.'],
        data: SpecData.none,
        push: (_) => AppRoutes.entryNew(RecordDirection.received),
      ),
      SpecState(
        'received_error',
        '행사를 안 골랐을 때',
        when: '행사를 고르지 않고 저장했을 때',
        data: SpecData.none,
        height: 1152,
        push: (_) => AppRoutes.entryNew(RecordDirection.received),
        act: (env) => env.tap(TestIds.formSave),
      ),
    ]),
    SpecGroup('날짜 고르기', [
      SpecState(
        'date_ios',
        '아이폰',
        when: '날짜 칸을 눌렀을 때',
        points: const ['아래에서 돌림판이 올라온다. [완료]를 눌러야 바뀐다.'],
        push: (_) => AppRoutes.entryNew(RecordDirection.sent),
        act: (env) => env.tap(TestIds.formDate),
      ),
      SpecState(
        'date_android',
        '안드로이드',
        when: '날짜 칸을 눌렀을 때',
        points: const ['달력 창이 가운데에 뜬다.'],
        platform: _android,
        push: (_) => AppRoutes.entryNew(RecordDirection.sent),
        act: (env) => env.tap(TestIds.formDate),
      ),
    ]),
    SpecGroup('저장', [
      SpecState(
        'saving',
        '저장하는 중',
        when: '회원이 저장을 눌러 서버에 보내는 동안',
        points: const ['버튼 안에서 동그라미가 돌고, 다시 눌러지지 않는다.'],
        member: true,
        push: (_) => AppRoutes.entryNew(RecordDirection.sent),
        act: (env) async {
          await _fillEntry(env);
          _holdServer(env);
          await env.tap(TestIds.formSave);
        },
      ),
      SpecState(
        'saved',
        '저장 완료',
        when: '저장에 성공했을 때',
        points: const ['화면이 닫히고 목록 맨 위에 바로 보인다.'],
        push: (_) => AppRoutes.entryNew(RecordDirection.sent),
        act: (env) async {
          await _fillEntry(env);
          await env.tap(TestIds.formSave);
        },
      ),
      SpecState(
        'save_offline',
        '저장 실패 · 인터넷 없음',
        when: '회원이 인터넷 없이 저장했을 때',
        points: const ['적은 내용은 그대로 남는다. 비회원은 인터넷이 없어도 저장된다.'],
        member: true,
        push: (_) => AppRoutes.entryNew(RecordDirection.sent),
        act: (env) async {
          await _fillEntry(env);
          env.server.offline = true;
          await env.tap(TestIds.formSave);
        },
      ),
    ]),
    SpecGroup('수정', [
      SpecState(
        'edit',
        '기록 수정',
        when: '목록에서 기록을 눌렀을 때',
        points: const ['적어 둔 값이 채워져 있고, 버튼은 [수정하기]다.'],
        height: 1152,
        act: (env) => env.tapOn(find.byType(LedgerEntryTile).first),
      ),
      SpecState('not_found', '이미 지워진 기록', when: '다른 기기에서 지운 기록을 열었을 때', push: (_) => AppRoutes.entryEdit(999999)),
    ]),
  ],
);

// ── 6. 받아요 · 행사 ───────────────────────────

final _event = SpecFeature(
  'event',
  '받아요 · 행사',
  purpose: '결혼식 · 돌잔치 같은 내 행사를 만들고, 누가 얼마나 마음을 전했는지 행사별로 모아 본다.',
  entry: '하단 탭 › 받아요',
  flow: const ['행사 만들기', '행사 안에서 받은 마음 기록', '화환 사진 넣기', '행사별 합계 · 인원 확인'],
  rules: const [
    '행사 이름(30자)과 종류는 필수, 메모(200자)는 선택이다.',
    '행사 이름뿐 아니라 마음을 준 사람 이름으로도 찾는다.',
    '행사의 날짜 · 종류를 바꾸면 안에 있는 받은 기록도 함께 바뀐다.',
    '행사를 지우면 안의 기록과 사진도 모두 지워지고 되돌릴 수 없다.',
  ],
  design: const ['카드 한 장이 행사 하나. 종류 · 날짜 · 받은 합계 · 인원을 보여 준다.', '행사 안 목록에는 종류 대신 사람마다 다른 관계를 보여 준다.'],
  groups: [
    SpecGroup('행사 목록', [
      const SpecState('list', '행사 있음', when: '만든 행사가 1개 이상일 때', tab: TestIds.tabReceived),
      const SpecState('empty', '행사 없음', when: '만든 행사가 하나도 없을 때', data: SpecData.none, tab: TestIds.tabReceived),
      SpecState(
        'search',
        '검색 결과',
        when: '행사나 사람 이름을 적었을 때',
        tab: TestIds.tabReceived,
        act: (env) => env.type(TestIds.eventSearch, '결혼'),
      ),
      SpecState(
        'no_match',
        '찾는 행사 없음',
        when: '검색 결과가 0개일 때',
        tab: TestIds.tabReceived,
        act: (env) => env.type(TestIds.eventSearch, '없는행사'),
      ),
      const SpecState('list_dark', '다크', when: '화면 모드가 다크일 때', dark: true, tab: TestIds.tabReceived),
    ]),
    SpecGroup('행사 만들기 · 수정', [
      SpecState('form_new', '행사 만들기', when: '[행사 만들기]를 눌렀을 때', push: (_) => AppRoutes.eventNew),
      SpecState(
        'form_errors',
        '빠진 칸 있음',
        when: '이름이나 종류를 비우고 저장했을 때',
        push: (_) => AppRoutes.eventNew,
        act: (env) => env.tap(TestIds.eventFormSave),
      ),
      SpecState(
        'form_edit',
        '행사 수정',
        when: '행사 안에서 연필 버튼을 눌렀을 때',
        points: const ['받은 기록도 함께 바뀐다는 안내가 메모 아래에 나온다.'],
        height: 900,
        before: _findWedding(),
        push: (env) => AppRoutes.eventEdit(env.target),
      ),
    ]),
    SpecGroup('행사 안', [
      SpecState('detail', '받은 기록 있음', when: '행사를 눌렀을 때', before: _findWedding(photos: 4), push: _openEvent),
      SpecState(
        'detail_empty',
        '받은 기록 없음',
        when: '방금 만든 행사를 열었을 때',
        before: (env) async => env.target = await env.addEvent('우리 집들이', typeId: 5),
        push: _openEvent,
      ),
      SpecState(
        'detail_missing',
        '이미 지워진 행사',
        when: '다른 기기에서 지운 행사를 열었을 때',
        push: (_) => AppRoutes.eventDetail(999999),
      ),
      SpecState(
        'entry_with_photo',
        '사진이 연결된 기록 삭제',
        when: '화환 사진이 연결된 기록을 지울 때',
        points: const ['사진은 되돌릴 수 없어서 이때만 먼저 묻는다. 사진이 없으면 바로 지우고 [되돌리기]를 보여 준다.'],
        before: _findWedding(photos: 4),
        push: _openEvent,
        act: (env) async {
          await env.swipe(find.byType(LedgerEntryTile).first);
          await env.tapText('삭제');
        },
      ),
    ]),
    SpecGroup('행사 삭제', [
      SpecState(
        'delete',
        '기록이 있는 행사',
        when: '휴지통 버튼을 눌렀을 때',
        points: const ['함께 지워질 기록 수를 알려 준다.'],
        before: _findWedding(),
        push: _openEvent,
        act: (env) => env.tap(TestIds.eventDeleteButton),
      ),
      SpecState(
        'delete_empty',
        '기록이 없는 행사',
        when: '받은 기록이 0건일 때',
        before: (env) async => env.target = await env.addEvent('우리 집들이', typeId: 5),
        push: _openEvent,
        act: (env) => env.tap(TestIds.eventDeleteButton),
      ),
    ]),
  ],
);

// ── 7. 행사 사진 ─────────────────────────────

String _openPhotos(SpecEnv env) => AppRoutes.eventPhotos(env.target);

final _photo = SpecFeature(
  'photo',
  '행사 사진',
  purpose: '받은 화환 · 꽃 사진을 행사 안에 남기고, 누가 보냈는지 받은 기록과 이어 둔다.',
  entry: '받아요 › 행사 › 화환 · 사진',
  flow: const ['사진 찍기 · 앨범에서 고르기', '줄여서 저장', '눌러서 크게 보기', '보낸 분 · 메모 적기'],
  rules: const [
    '행사마다 30장까지. 앨범에서는 남은 장수만큼만 고를 수 있다.',
    '사진은 긴 변 1600, 목록용은 400 크기로 줄여 저장한다.',
    '보낸 분을 받은 기록에서 고르면 그 기록에 꽃 표시가 붙는다.',
    '비회원 사진은 이 기기에만 있고, 회원 사진은 본인만 볼 수 있는 서버 저장소에 올린다.',
    '회원은 인터넷이 없으면 사진을 넣을 수 없다.',
  ],
  design: const ['추가 칸은 늘 맨 앞에 두어 사진이 많아도 바로 누를 수 있다.', '크게 보기는 사진이 잘 보이게 화면 모드와 상관없이 검은 배경이다. 두 손가락으로 5배까지 확대한다.'],
  groups: [
    SpecGroup('행사 안의 사진 줄', [
      SpecState(
        'strip',
        '사진 있음 · 비회원',
        when: '로그인하지 않고 사진을 넣었을 때',
        points: const ['앱을 지우면 사진도 사라진다고 알려 준다.'],
        before: _findWedding(photos: 4),
        push: _openEvent,
      ),
      SpecState(
        'strip_member',
        '사진 있음 · 회원',
        when: '로그인하고 사진을 넣었을 때',
        points: const ['비회원 안내 글이 없다.'],
        member: true,
        before: _findWedding(photos: 4),
        push: _openEvent,
      ),
      SpecState('strip_empty', '사진 없음', when: '사진이 0장일 때', before: _findWedding(), push: _openEvent),
      SpecState(
        'strip_full',
        '30장을 다 채움',
        when: '사진이 30장일 때',
        points: const ['추가 칸이 흐려지고 눌리지 않는다.'],
        before: _findWedding(photos: 30),
        push: _openEvent,
      ),
    ]),
    SpecGroup('넣기', [
      SpecState(
        'source',
        '넣는 방법 고르기',
        when: '추가 칸을 눌렀을 때',
        before: _findWedding(photos: 4),
        push: _openEvent,
        act: (env) => env.tap(TestIds.eventPhotoAdd),
      ),
      SpecState(
        'adding',
        '저장하는 중',
        when: '고른 사진을 줄이고 올리는 동안',
        member: true,
        before: _findWedding(photos: 2),
        push: _openEvent,
        act: (env) async {
          _holdServer(env);
          await env.tap(TestIds.eventPhotoAdd);
          await env.tap(TestIds.photoAlbum);
        },
      ),
      SpecState(
        'added',
        '넣은 뒤',
        when: '사진을 넣었을 때',
        points: const ['보낸 분을 적으라고 이어서 알려 준다.'],
        before: _findWedding(),
        push: _openEvent,
        act: (env) async {
          env.picker.nextCount = 2;
          await env.tap(TestIds.eventPhotoAdd);
          await env.tapOnSlow(TestIds.photoAlbum, until: find.textContaining('사진 2장을 넣었어요'));
        },
      ),
    ]),
    SpecGroup('크게 보기', [
      SpecState(
        'viewer',
        '보낸 분 · 메모 있음',
        when: '받은 기록과 연결한 사진을 눌렀을 때',
        points: const ['보낸 분 옆에 받은 금액이 함께 나온다.'],
        before: _findWedding(photos: 4),
        push: _openPhotos,
      ),
      SpecState(
        'viewer_unknown',
        '보낸 분 없음',
        when: '아직 보낸 분을 적지 않았을 때',
        before: _findWedding(photos: 4),
        push: (env) => AppRoutes.eventPhotos(env.target, index: 3),
      ),
      SpecState(
        'info',
        '사진 정보 적기',
        when: '아래 글이나 연필 버튼을 눌렀을 때',
        points: const ['받은 기록에서 고르거나 직접 적는다. 이름이 같은 사람은 관계 · 금액을 붙여 구분한다.'],
        before: _findWedding(photos: 4),
        push: _openPhotos,
        act: (env) => env.tap(TestIds.photoEdit),
      ),
      SpecState(
        'delete',
        '사진 삭제',
        when: '휴지통 버튼을 눌렀을 때',
        points: const ['마지막 사진을 지우면 행사 화면으로 돌아간다.'],
        before: _findWedding(photos: 4),
        push: _openPhotos,
        act: (env) => env.tap(TestIds.photoDelete),
      ),
      SpecState('viewer_empty', '사진이 없음', when: '이미 지워진 사진을 열었을 때', before: _findWedding(), push: _openPhotos),
    ]),
  ],
);

// ── 8. 통계 ────────────────────────────────

final _stats = SpecFeature(
  'stats',
  '통계',
  purpose: '보내고 받은 마음이 얼마나 되는지, 언제 · 어떤 일로 · 누구와 주고받았는지 한눈에 본다.',
  entry: '하단 탭 › 통계',
  inOrder: false,
  flow: const ['보낸 · 받은 비율', '최근 12개월 흐름', '종류별 · 관계별', '많이 주고받은 사람 5명'],
  rules: const [
    '차액은 받은 마음에서 보낸 마음을 뺀 값이다. 받은 쪽이 많으면 +로 보인다.',
    '월별 흐름은 기록이 없는 달도 포함해 늘 12칸이다.',
    '관계를 비운 기록은 “미입력”으로 모은다.',
    '이름이 같아도 관계가 다르면 다른 사람으로 센다.',
  ],
  design: const ['보낸 마음과 받은 마음의 색은 앱 전체에서 같다.', '종류 · 관계 색은 7가지 차트 색을 순서대로 쓴다.'],
  groups: [
    SpecGroup('통계 화면', [
      const SpecState(
        'full',
        '보낸 마음 기준',
        when: '기록이 1건 이상일 때',
        points: ['처음에는 보낸 마음으로 나눠 보여 준다. (화면 전체를 펼친 모습)'],
        height: 2900,
        tab: TestIds.tabStats,
      ),
      SpecState(
        'received',
        '받은 마음 기준',
        when: '나눠 보기에서 [받은 마음]을 눌렀을 때',
        points: const ['종류별 · 관계별 카드만 바뀐다.'],
        height: 2900,
        tab: TestIds.tabStats,
        act: (env) => env.tap(TestIds.statsTypeDirection(RecordDirection.received)),
      ),
      SpecState(
        'selected',
        '조각을 눌렀을 때',
        when: '동그란 그래프의 한 조각을 눌렀을 때',
        points: const ['조각이 두꺼워지고 아래 이름이 굵어진다. 밖을 누르면 풀린다.'],
        tab: TestIds.tabStats,
        act: (env) async {
          final chart = env.tester.getRect(find.byType(PieChart).first);
          await env.tester.tapAt(chart.center + Offset(chart.width / 2 * 0.8, 0));
          await env.settle();
        },
      ),
      const SpecState('empty', '기록 없음', when: '기록이 하나도 없을 때', data: SpecData.none, tab: TestIds.tabStats),
      SpecState(
        'one_side',
        '한쪽만 기록 있음',
        when: '보낸 기록만 있고 받은 기록이 없을 때',
        points: const ['[받은 마음]으로 바꾸면 그래프 대신 안내 글이 나온다.'],
        data: SpecData.none,
        height: 2000,
        tab: TestIds.tabStats,
        before: (env) => env.addSent(),
        act: (env) => env.tap(TestIds.statsTypeDirection(RecordDirection.received)),
      ),
      const SpecState('dark', '다크', when: '화면 모드가 다크일 때', dark: true, tab: TestIds.tabStats),
    ]),
  ],
);

// ── 9. 엑셀 내보내기 ───────────────────────────

final _excel = SpecFeature(
  'excel',
  '엑셀 내보내기',
  purpose: '장부를 엑셀 파일로 꺼내 카톡 · 메일로 보내거나 휴대폰에 저장한다.',
  entry: '설정 › 데이터 › 엑셀로 내보내기',
  flow: const ['엑셀로 내보내기 누르기', '파일 만들기', '공유하기 또는 저장하기'],
  rules: const [
    '파일 이름은 마음장부_날짜.xlsx. 시트는 요약 · 보낸 마음 · 받은 마음 · 사람별 4개다.',
    '합계는 엑셀 함수로 들어 있어 숫자를 고치면 다시 계산된다.',
    '샘플로 둘러보는 중에 만들면 파일 이름에 “샘플”이 들어간다.',
    '파일은 서버에 올리지 않는다. 사용자가 고른 곳으로만 나간다.',
  ],
  design: const ['파일 이름과 담긴 건수를 먼저 보여 주고, 공유와 저장 중에 고르게 한다.'],
  groups: [
    SpecGroup('내보내기', [
      SpecState(
        'sheet',
        '파일이 만들어졌을 때',
        when: '기록이 1건 이상일 때',
        tab: TestIds.tabSettings,
        act: (env) => env.tap(TestIds.settingsExcelExport),
      ),
      SpecState(
        'sheet_offline',
        '회원 · 인터넷 없음',
        when: '회원이 인터넷이 끊긴 상태일 때',
        points: const ['마지막으로 받아 온 기록으로 만들었다고 빨간 글자로 알려 준다.'],
        member: true,
        tab: TestIds.tabSettings,
        act: (env) async {
          env.online.add(false);
          await env.settle();
          await env.wait(const Duration(seconds: 3)); // 끊김 안내 띠가 사라질 때까지
          await env.tap(TestIds.settingsExcelExport);
        },
      ),
      SpecState(
        'sheet_sample',
        '샘플 둘러보기 중',
        when: '샘플 데이터로 둘러보는 중일 때',
        points: const ['파일 이름에 “샘플”이 붙는다.'],
        data: SpecData.none,
        tab: TestIds.tabSettings,
        act: (env) async {
          await env.tap(TestIds.settingsSeed);
          await env.wait(const Duration(seconds: 3));
          await env.tap(TestIds.settingsExcelExport);
        },
      ),
      SpecState(
        'no_record',
        '기록 없음',
        when: '내보낼 기록이 0건일 때',
        points: const ['파일을 만들지 않는다.'],
        data: SpecData.none,
        tab: TestIds.tabSettings,
        act: (env) => env.tap(TestIds.settingsExcelExport),
      ),
      SpecState(
        'saved',
        '저장 완료',
        when: '[내 휴대폰에 저장]을 눌러 저장했을 때',
        tab: TestIds.tabSettings,
        act: (env) async {
          await env.tap(TestIds.settingsExcelExport);
          await env.tap(TestIds.excelSave);
        },
      ),
    ]),
  ],
);

// ── 10. 설정 ───────────────────────────────

final _settings = SpecFeature(
  'settings',
  '설정',
  purpose: '계정 · 경조사 종류 · 화면 모드 · 데이터를 한곳에서 관리한다.',
  entry: '하단 탭 › 설정',
  inOrder: false,
  flow: const ['계정', '기록 설정 (경조사 종류)', '화면 (화면 모드)', '데이터 (엑셀 · 샘플 · 지우기)', '정보 (공지 · 버전 · 약관)'],
  rules: const [
    '경조사 종류 이름은 1~10자, 같은 이름은 만들 수 없다.',
    '쓰고 있는 종류를 지우면 그 기록과 행사는 “기타”로 옮긴다. “기타”는 지울 수 없다.',
    '화면 모드는 이 기기에 저장되어 앱을 다시 켜도 그대로다.',
    '샘플 데이터는 메모리에만 있어 내 기록과 섞이지 않고, 앱을 끄면 사라진다.',
    '샘플로 둘러보는 동안에는 [모든 기록 지우기]를 숨긴다.',
  ],
  design: const ['되돌릴 수 없는 일(모두 지우기 · 탈퇴)은 빨간색으로 두고 한 번 더 묻는다.'],
  groups: [
    SpecGroup('설정 화면', [
      const SpecState(
        'guest',
        '비회원',
        when: '로그인하지 않았을 때',
        points: ['맨 위 카드를 누르면 로그인 화면이 열린다.'],
        height: 1132,
        tab: TestIds.tabSettings,
      ),
      const SpecState(
        'member',
        '회원',
        when: '로그인했을 때',
        points: ['맨 위 카드에 이름과 가입한 방법이 나오고, 누르면 내 계정이 열린다.'],
        member: true,
        height: 1132,
        tab: TestIds.tabSettings,
      ),
      SpecState(
        'sample',
        '샘플 둘러보기 중',
        when: '[샘플 데이터로 둘러보기]를 누른 뒤',
        points: const ['하단 탭 위에 안내 띠가 생긴다. 띠나 목록에서 끝낼 수 있다.'],
        height: 1132,
        data: SpecData.none,
        tab: TestIds.tabSettings,
        act: (env) => env.tap(TestIds.settingsSeed),
      ),
      const SpecState('dark', '다크', when: '화면 모드가 다크일 때', dark: true, height: 1132, tab: TestIds.tabSettings),
    ]),
    SpecGroup('화면 모드 · 데이터', [
      SpecState(
        'theme',
        '화면 모드 고르기',
        when: '화면 모드를 눌렀을 때',
        points: const ['고르면 바로 바뀐다. 처음 값은 휴대폰 설정 따라가기다.'],
        tab: TestIds.tabSettings,
        act: (env) => env.tap(TestIds.settingsThemeMode),
      ),
      SpecState(
        'clear',
        '모든 기록 지우기',
        when: '[모든 기록 지우기]를 눌렀을 때',
        tab: TestIds.tabSettings,
        act: (env) => env.tap(TestIds.settingsClear),
      ),
      SpecState(
        'cleared',
        '지운 뒤',
        when: '[모두 지우기]를 눌렀을 때',
        points: const ['지운 건수를 알려 준다.'],
        tab: TestIds.tabSettings,
        act: (env) async {
          await env.tap(TestIds.settingsClear);
          await env.tap(TestIds.dialogConfirm);
        },
      ),
    ]),
    SpecGroup('경조사 종류 관리', [
      SpecState(
        'types',
        '종류 목록',
        when: '경조사 종류 관리를 눌렀을 때',
        points: const ['“기타”에는 연필 대신 “기본”이라고 적힌다.'],
        push: (_) => AppRoutes.eventTypes,
      ),
      SpecState(
        'type_add',
        '종류 추가',
        when: '오른쪽 위 +를 눌렀을 때',
        push: (_) => AppRoutes.eventTypes,
        act: (env) => env.tap(TestIds.eventTypeAdd),
      ),
      SpecState(
        'type_rename',
        '이름 바꾸기',
        when: '종류를 눌렀을 때',
        push: (_) => AppRoutes.eventTypes,
        act: (env) => env.tapText('생일'),
      ),
      SpecState(
        'type_duplicate',
        '같은 이름',
        when: '이미 있는 이름으로 추가했을 때',
        push: (_) => AppRoutes.eventTypes,
        act: (env) async {
          await env.tap(TestIds.eventTypeAdd);
          await env.type(TestIds.dialogInput, '결혼');
          await env.tap(TestIds.dialogConfirm);
        },
      ),
      SpecState(
        'type_delete_used',
        '쓰는 종류 삭제',
        when: '기록이나 행사에서 쓰고 있는 종류를 지울 때',
        points: const ['몇 건이 “기타”로 옮겨지는지 알려 준다.'],
        push: (_) => AppRoutes.eventTypes,
        act: (env) async {
          await env.swipe(find.text('생일'));
          await env.tapText('삭제');
        },
      ),
      SpecState(
        'type_delete_unused',
        '안 쓰는 종류 삭제',
        when: '아무 데서도 쓰지 않는 종류를 지울 때',
        data: SpecData.none,
        push: (_) => AppRoutes.eventTypes,
        act: (env) async {
          await env.swipe(find.text('생일'));
          await env.tapText('삭제');
        },
      ),
    ]),
    SpecGroup('정보', [
      SpecState(
        'privacy',
        '개인정보 처리방침',
        when: '개인정보 처리방침을 눌렀을 때',
        points: const ['앱 안에 글이 들어 있어 인터넷 없이도 열린다.'],
        push: (_) => AppRoutes.privacyPolicy,
      ),
    ]),
  ],
);

// ── 11. 내 계정 ──────────────────────────────

final _account = SpecFeature(
  'account',
  '내 계정',
  purpose: '로그인 방법을 더 연결하고, 로그아웃하거나 탈퇴한다.',
  entry: '설정 › 계정 카드 (회원만)',
  flow: const ['내 계정 열기', '로그인 방법 연결 · 로그아웃 · 탈퇴', '확인 창', '시작 화면'],
  rules: const [
    '카카오와 Apple을 모두 연결하면 어느 쪽으로 로그인해도 같은 계정이다.',
    '로그아웃하면 계정 기록은 이 기기에서 보이지 않고, 다시 로그인하면 돌아온다.',
    '탈퇴하면 계정과 서버의 기록 · 사진이 모두 지워지고 되돌릴 수 없다.',
    '로그인하기 전에 이 기기에 적은 장부는 로그아웃 · 탈퇴 뒤에도 남는다.',
  ],
  design: const ['로그아웃과 회원 탈퇴는 실수로 누르지 않게 화면 아래에 작은 글씨로 둔다.'],
  groups: [
    SpecGroup('내 계정 화면', [
      SpecState('ios', '아이폰 · 카카오만', when: '카카오로 가입하고 Apple은 연결하지 않았을 때', member: true, push: (_) => AppRoutes.profile),
      SpecState(
        'ios_linked',
        '아이폰 · 둘 다 연결',
        when: 'Apple까지 연결했을 때',
        member: true,
        before: (env) => env.auth.linkApple(),
        push: (_) => AppRoutes.profile,
      ),
      SpecState(
        'android',
        '안드로이드',
        when: '안드로이드에서 열었을 때',
        points: const ['Apple 로그인 줄이 없다.'],
        member: true,
        platform: _android,
        push: (_) => AppRoutes.profile,
      ),
      SpecState(
        'linking',
        '연결하는 중',
        when: '[연결하기]를 누른 뒤',
        member: true,
        push: (_) => AppRoutes.profile,
        act: (env) async {
          env.auth.hold = Completer<void>();
          await env.tapText('연결하기');
        },
      ),
      SpecState(
        'link_failed',
        '이미 다른 계정에 쓰임',
        when: '연결하려는 Apple 계정으로 가입한 마음장부 계정이 따로 있을 때',
        member: true,
        push: (_) => AppRoutes.profile,
        act: (env) async {
          env.auth.failNext = AuthFailureType.alreadyLinkedElsewhere;
          await env.tapText('연결하기');
        },
      ),
    ]),
    SpecGroup('로그아웃 · 탈퇴', [
      SpecState(
        'sign_out',
        '로그아웃 확인',
        when: '로그아웃을 눌렀을 때',
        member: true,
        push: (_) => AppRoutes.profile,
        act: (env) => env.tap(TestIds.settingsSignOut),
      ),
      SpecState(
        'delete',
        '탈퇴 확인',
        when: '회원 탈퇴를 눌렀을 때',
        points: const ['되돌릴 수 없는 일이라 버튼이 빨간색이다.'],
        member: true,
        push: (_) => AppRoutes.profile,
        act: (env) => env.tap(TestIds.settingsDeleteAccount),
      ),
    ]),
  ],
);

// ── 12. 공통 동작 ─────────────────────────────

final _common = SpecFeature(
  'common',
  '공통 동작',
  purpose: '모든 기능에서 똑같이 보이고 움직이는 것. 안내 띠 · 기다리는 화면 · 인터넷이 끊겼을 때.',
  entry: '앱 전체',
  flow: const ['누름', '0.3초 안에 끝나면 바로 결과', '더 걸리면 기다리는 화면', '성공 · 실패를 안내 띠로 알림'],
  rules: const [
    '저장 · 로그인처럼 기다려야 하는 동안에는 화면 조작과 뒤로 가기를 막는다.',
    '기다리는 화면은 0.3초가 지나야 나온다. (빨리 끝나는 일에서 깜빡이지 않게)',
    '회원은 서버에 저장돼야 기기에도 남는다. 인터넷이 없으면 저장되지 않는다.',
    '비회원은 인터넷이 없어도 안내 없이 그대로 저장된다.',
    '끊김 안내는 끊길 때마다 한 번만 뜬다.',
  ],
  design: const ['안내 띠는 2초, 되돌리기처럼 버튼이 있으면 4초 동안 보인다. 새 안내가 뜨면 앞의 것은 바로 사라진다.', '성공은 초록, 실패는 빨강, 단순 안내는 꿀색 아이콘을 쓴다.'],
  groups: [
    SpecGroup('기다리는 화면', [
      SpecState(
        'loading',
        '처리하는 중',
        when: '0.3초가 넘게 걸릴 때',
        points: const ['무엇을 하는 중인지 글로 알려 준다.'],
        member: true,
        push: (_) => AppRoutes.profile,
        act: (env) async {
          env.auth.hold = Completer<void>();
          await env.tap(TestIds.settingsDeleteAccount);
          await env.tap(TestIds.dialogConfirm);
        },
      ),
      SpecState(
        'loading_slow',
        '오래 걸릴 때',
        when: '10초가 넘게 걸릴 때',
        points: const ['멈춘 것이 아니라고 안심시키는 글이 더 나온다.'],
        member: true,
        push: (_) => AppRoutes.profile,
        act: (env) async {
          env.auth.hold = Completer<void>();
          await env.tap(TestIds.settingsDeleteAccount);
          await env.tap(TestIds.dialogConfirm);
          await env.wait(const Duration(seconds: 11));
        },
      ),
    ]),
    SpecGroup('안내 띠', [
      SpecState(
        'toast_success',
        '성공',
        when: '저장 · 연결 등을 마쳤을 때',
        tab: TestIds.tabReceived,
        push: (_) => AppRoutes.eventNew,
        act: (env) async {
          await env.type(TestIds.eventFormTitle, '우리 집들이');
          await env.tapText('집들이');
          await env.tap(TestIds.eventFormSave);
        },
      ),
      SpecState(
        'toast_offline',
        '실패 · 인터넷 끊김',
        when: '회원이 쓰는 중에 인터넷이 끊겼을 때',
        points: const ['이미 받아 둔 기록은 계속 볼 수 있다.'],
        member: true,
        act: (env) async {
          env.online.add(false);
          await env.settle();
        },
      ),
      SpecState(
        'toast_info',
        '단순 안내',
        when: '지움 · 둘러보기 시작 등을 알릴 때',
        data: SpecData.none,
        act: (env) async {
          await env.tap(TestIds.tabSettings);
          await env.tap(TestIds.settingsSeed);
          await env.tap(TestIds.tabSent);
        },
      ),
    ]),
  ],
);
