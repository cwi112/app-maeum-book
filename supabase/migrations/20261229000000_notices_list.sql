-- 공지 표를 세 가지 바꾼다. 쓰는 법: docs/NOTICE_POPUP.md
--
-- 1) snooze_3days 칸: true면 공지 창에 "3일 동안 보지 않기" 체크 박스가 보인다. (기본 false)
-- 2) 읽기 규칙: 기간이 끝난 공지도 앱의 "설정 › 공지사항" 목록에서 볼 수 있게 한다.
--    창으로 띄울지는 앱이 end_date를 보고 정한다. (1.2.12부터)
--    꺼 둔 공지(is_active = false)와 시작일 전 공지는 지금처럼 앱에서 보이지 않는다.
-- 3) is_active 기본값: true → false. 새 공지는 꺼진 채로 저장되고, true로 바꿔야 사용자에게 보인다.
--    (미리보기로 확인한 뒤 게시할지 정하도록. 이미 있는 공지의 값은 바뀌지 않는다)
--
-- 앱은 여전히 읽기만 할 수 있다. 다른 표는 건드리지 않는다.
--
-- 적용: Supabase 대시보드 → SQL Editor → New query → 이 파일 내용 붙여 넣기 → Run (여러 번 실행해도 안전)
--       1.2.12를 배포하기 **전에** 적용해야 한다. (칸이 없으면 앱이 공지를 읽지 못한다)

alter table public.notices add column if not exists snooze_3days boolean not null default false;
alter table public.notices alter column is_active set default false;

comment on column public.notices.snooze_3days is '"3일 동안 보지 않기" 체크 박스 보이기 true · 숨기기 false(기본)';
comment on column public.notices.is_active is '게시 true · 안 함 false(기본). false면 창과 공지사항 목록 어디에도 안 보임';
comment on column public.notices.end_date is '창을 띄우는 마지막 날. 지나면 창은 안 뜨고 공지사항 목록에만 남음. 비워 두면 끌 때까지 계속';

drop policy if exists "켜진 공지 읽기" on public.notices;
create policy "켜진 공지 읽기" on public.notices
  for select to anon, authenticated
  using (is_active and start_date <= (now() at time zone 'Asia/Seoul')::date);

-- ── 확인 (결과: 칸 1 · 게시 기본값 false · 규칙 1 · 읽기 true · 쓰기 false 이면 정상) ──
select
  (select count(*) from information_schema.columns
    where table_schema = 'public' and table_name = 'notices' and column_name = 'snooze_3days') as 칸,
  (select column_default from information_schema.columns
    where table_schema = 'public' and table_name = 'notices' and column_name = 'is_active') as 게시_기본값,
  (select count(*) from pg_policies where schemaname = 'public' and tablename = 'notices') as 규칙,
  has_table_privilege('anon', 'public.notices', 'select') as 읽기,
  has_table_privilege('anon', 'public.notices', 'insert, update, delete') as 쓰기;
