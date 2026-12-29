-- 공지의 마지막 날(end_date)을 필수로 한다. 쓰는 법: docs/NOTICE_POPUP.md
--
-- 비워 두면 새로 설치한 사람에게 오래된 공지까지 차례로 뜨기 때문이다.
-- not valid: 이미 들어 있는 줄은 그대로 두고, 새로 넣거나 고치는 줄부터 검사한다.
--            (마지막 날이 빈 예전 줄도, 고칠 때는 마지막 날을 같이 적어야 저장된다)
--
-- 적용: Supabase 대시보드 → SQL Editor → New query → 이 파일 내용 붙여 넣기 → Run (여러 번 실행해도 안전)
--       앱 배포는 필요 없다.

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.notices'::regclass and conname = 'notices_end_date_required'
  ) then
    alter table public.notices
      add constraint notices_end_date_required check (end_date is not null) not valid;
  end if;
end $$;

comment on column public.notices.end_date is '필수. 창을 띄우는 마지막 날. 지나면 창은 안 뜨고 공지사항 목록에만 남음';

-- ── 확인 (결과: 규칙 1 · 비우면 "거부" · 적으면 "저장됨" 이면 정상) ──
-- 시험으로 넣은 줄은 바로 되돌려서 남지 않는다.
do $$
begin
  perform set_config('check.empty', '저장됨', false), set_config('check.filled', '거부', false);
  begin
    insert into public.notices (title, content) values ('시험', '시험');
    raise exception using errcode = 'P0001';
  exception
    when check_violation then perform set_config('check.empty', '거부', false);
    when raise_exception then null;
  end;
  begin
    insert into public.notices (title, content, end_date) values ('시험', '시험', current_date + 7);
    raise exception using errcode = 'P0001';
  exception
    when check_violation then null;
    when raise_exception then perform set_config('check.filled', '저장됨', false);
  end;
end $$;

select
  (select count(*) from pg_constraint
    where conrelid = 'public.notices'::regclass and conname = 'notices_end_date_required') as 규칙,
  current_setting('check.empty') as 비우면,
  current_setting('check.filled') as 적으면,
  (select count(*) from public.notices) as 공지_개수;
