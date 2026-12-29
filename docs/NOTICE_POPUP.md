# 공지 팝업 · 공지사항 목록

앱을 다시 배포하지 않고, Supabase 표에 한 줄을 넣어 공지를 보여 준다.

- **공지 창**: 메인 화면에 뜬다. 제목 · 내용 · [확인]. 필요하면 [3일 동안 보지 않기] 버튼도 보인다.
- **공지사항 목록**: 설정 › 정보 › 공지사항. 기간이 끝난 공지까지 최신순으로 50개를 보여 준다.
- 로그인하지 않은 사람에게도 보인다. 앱을 열어야 보인다. (휴대폰 알림이 아님)
- 공지 창은 1.2.11부터, 3일 동안 보지 않기와 목록은 1.2.12부터 들어 있다. (1.2.12는 체크 박스, 1.2.13부터 버튼)

## 공지 올리기

1. **미리보기**: [tool/notice_preview.html](../tool/notice_preview.html)을 두 번 눌러 브라우저로 연다. 글을 적으면 앱에서 보일 모습이 바로 보인다. (서버와 연결되지 않아 사용자에게 보일 일이 없다)
2. **저장**: [Supabase에 넣을 글 복사]를 누르고, [Supabase](https://supabase.com/dashboard) → 마음장부 프로젝트 → **SQL Editor** → 새 쿼리에 붙여 넣고 **Run**. 이때는 꺼진 채(`is_active` = `false`)로 저장된다.
3. **내 폰에서 먼저 보기**: **Table Editor** → `notices` 표 → 그 줄의 `is_test`와 `is_active`를 모두 `true`로 바꾼다. TestFlight로 설치한 앱(1.2.13부터)에서만 보인다.
4. **게시**: `is_test`를 `false`로 바꾸면 모든 사용자에게 보인다.

| `is_active` | `is_test` | 보이는 곳 |
|---|---|---|
| `false` | 상관없음 | 아무 데도 안 보임 |
| `true` | `true` | 테스트 앱만 (TestFlight · 개발 중인 앱) |
| `true` | `false` | **모든 사용자** |

1번에서 "테스트 앱만"이나 "모든 사용자"를 고르고 복사하면 3 · 4번을 건너뛸 수 있다. 테스트 앱에서 이미 [확인]을 누른 공지는 게시한 뒤에도 그 폰에는 다시 뜨지 않는다.

**앱스토어 심사를 제출하기 전에는 테스트 공지를 끈다.** 애플 심사 기기도 테스트 앱으로 인식될 수 있다.
SQL 대신 Table Editor의 **Insert row**로 직접 적어도 된다.

| 칸 | 적는 것 |
|---|---|
| `title` | 제목 (40자까지) |
| `content` | 내용 (1000자까지, 줄 바꿈 가능) |
| `is_active` | **게시** `true` · 게시 안 함 `false`(기본) |
| `is_test` | 테스트 앱에서만 보이기 `true` · 모두에게 보이기 `false`(기본) |
| `snooze_3days` | "3일 동안 보지 않기" 보이기 `true` · 숨기기 `false`(기본) |
| `end_date` | **필수.** 창을 띄우는 마지막 날. 지나면 목록에만 남는다. 비워 두면 `notices_end_date_required` 오류가 나고 저장되지 않는다 |
| `start_date` | 시작일. 비워 두면 오늘 (앞날을 적으면 그날부터 보임) |
| `id` · `created_at` | 비워 둔다 (자동) |

날짜는 한국 시간 기준이다.

## 창이 다시 뜨는 규칙

| 공지 | [확인] | [3일 동안 보지 않기] |
|---|---|---|
| 기본 (`snooze_3days` = `false`) | 다시 안 뜸 | (버튼 없음) |
| `snooze_3days` = `true` | 앱을 껐다 켜면 다시 뜸 | 3일 뒤에 다시 뜸 |

앱을 켤 때 확인하고, 다른 앱에 갔다 돌아올 때는 30분에 한 번만 다시 확인한다. **앱을 계속 보고 있는 사람에게는 바로 뜨지 않으니** 점검 공지는 하루 이틀 전에 올린다.

## 끄기 · 고치기

| 하고 싶은 일 | 방법 |
|---|---|
| 창만 그만 띄우기 (목록에는 남김) | `end_date`를 어제 날짜로 (시작일보다 빠를 수는 없다) |
| 창과 목록에서 모두 내리기 | `is_active`를 `false`로 |
| 오타 고치기 | 그 줄의 글을 고친다. 이미 [확인]을 누른 사람에게는 다시 뜨지 않는다 |
| 모두에게 다시 띄우기 | **새 줄**로 넣는다 |

## 알아 둘 것

- 내용이 길면 창은 화면의 40% 높이까지만 커지고, 나머지는 창 안에서 스크롤해서 읽는다.
- 띄울 공지가 여러 개면 나중에 넣은 것부터 **하나씩 차례로** 뜬다. 한 번에 3개까지만 뜨고, 이미 확인했거나 숨긴 공지는 건너뛴다. (1.2.15부터. 그전 버전은 가장 나중에 넣은 것 하나만)
- 마지막 날이 필수인 이유: 비워 두면 새로 설치한 사람에게 옛 공지까지 차례로 뜬다. 필수가 되기 전에 넣은 공지는 고칠 때 마지막 날을 같이 적어야 저장된다.
- 앱을 쓰는 모든 사람이 볼 수 있으니 개인정보를 적지 않는다.
- 업데이트 안내 창이 있으면 그 창이 먼저 보인다.
- 인터넷이 없으면 창은 뜨지 않고, 목록에는 [다시 시도]가 보인다. 앱은 그대로 쓸 수 있다.

## 동작 원리 (코드 위치)

| 무엇 | 어디 |
|---|---|
| 표 · 읽기 권한 (앱은 게시한 공지를 읽기만) | [20261227000000_notices.sql](../supabase/migrations/20261227000000_notices.sql), [20261229000000_notices_list.sql](../supabase/migrations/20261229000000_notices_list.sql), [20261229010000_notices_test_only.sql](../supabase/migrations/20261229010000_notices_test_only.sql), [20261229020000_notices_end_date_required.sql](../supabase/migrations/20261229020000_notices_end_date_required.sql) |
| 공지 읽기 | [notice_repository.dart](../lib/data/repositories/notice_repository.dart) |
| 확인 시점 · 확인한 공지 기억 | [notice_view_model.dart](../lib/ui/notice/notice_view_model.dart) |
| 창 띄우기 | [notice_gate.dart](../lib/ui/notice/notice_gate.dart) — [main_view.dart](../lib/ui/main/main_view.dart)를 감쌈 |
| 공지사항 목록 | [notice_list_view.dart](../lib/ui/notice/notice_list_view.dart) |
| 미리보기 페이지 (앱 디자인을 바꾸면 같이 바꾼다) | [notice_preview.html](../tool/notice_preview.html) |

SQL 파일은 날짜 순서대로 Supabase **SQL Editor**에서 한 번씩 실행한다. (운영 서버에는 2026-12-29까지 모두 적용함)
