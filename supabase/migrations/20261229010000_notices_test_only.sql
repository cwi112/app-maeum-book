-- 공지 표에 is_test 칸을 더한다. 쓰는 법: docs/NOTICE_POPUP.md
--
-- true면 테스트 앱(TestFlight · 개발 중인 앱)에서만 보이고, 앱스토어 앱에서는 보이지 않는다. (기본 false)
-- 걸러 내는 일은 앱이 한다. (1.2.13부터) 비밀 글이 아니니, 테스트 공지에도 개인정보를 적지 않는다.
--
-- 적용: Supabase 대시보드 → SQL Editor → New query → 이 파일 내용 붙여 넣기 → Run (여러 번 실행해도 안전)
--       1.2.13을 배포하기 **전에** 적용해야 한다. (칸이 없으면 앱이 공지를 읽지 못한다)

alter table public.notices add column if not exists is_test boolean not null default false;

comment on column public.notices.is_test is '테스트 앱(TestFlight)에서만 보이기 true · 모두에게 보이기 false(기본). is_active도 true여야 보인다';
comment on column public.notices.snooze_3days is '"3일 동안 보지 않기" 버튼 보이기 true · 숨기기 false(기본)';

-- ── 확인 (결과: 칸 1 · 읽기 true · 쓰기 false 이면 정상) ──
select
  (select count(*) from information_schema.columns
    where table_schema = 'public' and table_name = 'notices' and column_name = 'is_test') as 칸,
  has_table_privilege('anon', 'public.notices', 'select') as 읽기,
  has_table_privilege('anon', 'public.notices', 'insert, update, delete') as 쓰기;
