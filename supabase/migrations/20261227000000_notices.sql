-- 공지 팝업. 쓰는 법: docs/NOTICE_POPUP.md
--
-- 표에 한 줄 넣으면, 앱을 켤 때 메인 화면에 제목 · 내용 · [확인] 창이 뜬다. (앱 배포 필요 없음)
--
-- 보안
-- - 앱(로그인 · 비로그인 모두)은 "켜져 있고 기간 안인" 공지를 **읽기만** 할 수 있다.
-- - 쓰기 · 고치기 · 지우기는 Supabase 대시보드에서만 된다.
-- - 개인정보를 적지 않는다. (앱을 쓰는 모든 사람에게 보이는 글)
--
-- 적용: Supabase 대시보드 → SQL Editor → New query → 이 파일 내용 붙여 넣기 → Run
--       여러 번 실행해도 안전하다. 다른 표는 건드리지 않는다.

create table if not exists public.notices (
  id bigint generated always as identity primary key,
  title text not null check (char_length(title) between 1 and 40),
  content text not null check (char_length(content) between 1 and 1000),
  is_active boolean not null default true,
  -- 날짜는 한국 시간 기준
  start_date date not null default ((now() at time zone 'Asia/Seoul')::date),
  end_date date,
  created_at timestamptz not null default now(),
  check (end_date is null or end_date >= start_date)
);

comment on table public.notices is '앱 메인 화면 공지 팝업. 새 공지는 새 줄로 넣는다 (이미 확인한 사람에게는 같은 줄이 다시 뜨지 않음)';
comment on column public.notices.id is '공지 번호 (비워 두면 자동)';
comment on column public.notices.title is '제목 (40자까지)';
comment on column public.notices.content is '내용 (1000자까지, 줄 바꿈 가능)';
comment on column public.notices.is_active is '켜기 true · 끄기 false';
comment on column public.notices.start_date is '시작일 (비워 두면 오늘)';
comment on column public.notices.end_date is '마지막 날 (그날까지 보임). 비워 두면 끌 때까지 계속';
comment on column public.notices.created_at is '넣은 시각 (자동)';

-- 읽기만 허용
revoke all on public.notices from anon, authenticated;
grant select on public.notices to anon, authenticated;

alter table public.notices enable row level security;

drop policy if exists "켜진 공지 읽기" on public.notices;
create policy "켜진 공지 읽기" on public.notices
  for select to anon, authenticated
  using (
    is_active
    and start_date <= (now() at time zone 'Asia/Seoul')::date
    and (end_date is null or end_date >= (now() at time zone 'Asia/Seoul')::date)
  );

-- ── 확인 (결과: 표 1 · 규칙 1 · 읽기 true · 쓰기 false 이면 정상) ──
select
  (select count(*) from pg_tables where schemaname = 'public' and tablename = 'notices') as 표,
  (select count(*) from pg_policies where schemaname = 'public' and tablename = 'notices') as 규칙,
  has_table_privilege('anon', 'public.notices', 'select') as 읽기,
  has_table_privilege('anon', 'public.notices', 'insert, update, delete') as 쓰기;
