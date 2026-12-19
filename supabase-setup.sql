-- نظام إدارة الحراسات الأمنية: إعداد قاعدة البيانات في Supabase
-- شغّل هذا الملف كاملاً مرة واحدة من: SQL Editor ثم New query ثم Run
-- غيّر البريد في آخر سطر إلى بريدك قبل التشغيل

create table if not exists public.docs (
  col text not null,
  id text not null,
  body jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (col, id)
);
alter table public.docs replica identity full;
alter table public.docs enable row level security;

-- قائمة الموظفين المسموح لهم (بالبريد الإلكتروني)
create table if not exists public.staff (email text primary key);
alter table public.staff enable row level security;
revoke all on public.staff from anon, authenticated;

create or replace function public.is_staff() returns boolean
language sql security definer set search_path = public stable as $$
  select exists (
    select 1 from public.staff
    where lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  )
$$;
revoke all on function public.is_staff() from anon;

drop policy if exists docs_staff on public.docs;
create policy docs_staff on public.docs
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

do $$ begin
  alter publication supabase_realtime add table public.docs;
exception when duplicate_object then null; end $$;

-- أضف بريدك هنا (وأي موظف تبي تسمح له لاحقاً بنفس الطريقة)
insert into public.staff (email) values ('PUT_YOUR_EMAIL_HERE') on conflict do nothing;
