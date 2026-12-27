# 공지 팝업

앱을 다시 배포하지 않고, Supabase 표에 한 줄을 넣어 **메인 화면에 공지 창**을 띄운다. 창에는 제목 · 내용 · [확인] 버튼만 있다.

- 앱을 켤 때 확인하고, 앱으로 돌아올 때는 30분에 한 번만 다시 확인한다.
- [확인]을 누른 사람에게는 같은 공지가 다시 뜨지 않는다.
- 로그인하지 않은 사람에게도 뜬다.
- 앱을 열어야 보인다. (휴대폰 알림이 아님)
- **이 기능은 1.2.11부터 들어 있다.** 1.2.10 이하 앱에는 뜨지 않는다.

## 공지 띄우기

1. [Supabase](https://supabase.com/dashboard)에 로그인 → 마음장부 프로젝트 → 왼쪽 **Table Editor** → `notices` 표
2. **Insert → Insert row** (줄 추가)
3. 아래처럼 적고 **Save**

| 칸 | 적는 것 |
|---|---|
| `title` | 제목 (40자까지) |
| `content` | 내용 (1000자까지, 줄 바꿈 가능) |
| `end_date` | 마지막 날. 그날까지 보인다. 비워 두면 끌 때까지 계속 |
| `start_date` | 시작일. 비워 두면 오늘 (앞날을 적으면 그날부터 보임) |
| `is_active` | 켜기 `true`(기본) · 끄기 `false` |
| `id` · `created_at` | 비워 둔다 (자동) |

저장하면 바로 적용된다. 날짜는 한국 시간 기준이다.

## 끄기 · 고치기

| 하고 싶은 일 | 방법 |
|---|---|
| 바로 끄기 | 그 줄의 `is_active`를 `false`로 |
| 오타 고치기 | 그 줄의 글을 고친다. 이미 [확인]을 누른 사람에게는 다시 뜨지 않는다 |
| 모두에게 다시 띄우기 | **새 줄**로 넣는다 |

## 알아 둘 것

- 켜진 공지가 여러 개면 **가장 나중에 넣은 것 하나만** 뜬다.
- 앱을 쓰는 모든 사람이 볼 수 있으니 개인정보를 적지 않는다.
- 업데이트 안내 창이 있으면 그 창이 먼저 보인다.
- 인터넷이 없거나 Supabase가 멈춰 있으면 공지는 뜨지 않고, 앱은 그대로 쓸 수 있다.

## 동작 원리 (코드 위치)

| 무엇 | 어디 |
|---|---|
| 표 · 읽기 권한 (앱은 켜진 공지를 읽기만) | [20261227000000_notices.sql](../supabase/migrations/20261227000000_notices.sql) |
| 공지 읽기 | [notice_repository.dart](../lib/data/repositories/notice_repository.dart) |
| 확인 시점 · 확인한 공지 기억 | [notice_view_model.dart](../lib/ui/notice/notice_view_model.dart) |
| 창 띄우기 | [notice_gate.dart](../lib/ui/notice/notice_gate.dart) — [main_view.dart](../lib/ui/main/main_view.dart)를 감쌈 |

처음 한 번은 위 SQL 파일을 Supabase **SQL Editor**에서 실행해 표를 만들어야 한다.
