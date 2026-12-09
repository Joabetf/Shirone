-- Shirone Estudos: proposed migration. Apply ONLY to a dedicated project.
begin;
create schema if not exists shirone_private;
revoke all on schema shirone_private from public;
grant usage on schema shirone_private to authenticated;
create table public.shirone_profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 role text not null default 'student' check(role in ('owner','admin','editor','student')),
 created_at timestamptz not null default now()
);
create function shirone_private.current_role() returns text language sql stable security definer set search_path='' as $$
 select role from public.shirone_profiles where id=(select auth.uid())
$$;
revoke all on function shirone_private.current_role() from public;
grant execute on function shirone_private.current_role() to authenticated;
create function shirone_private.create_profile() returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into public.shirone_profiles(id) values(new.id) on conflict do nothing;
 return new;
end;
$$;
revoke all on function shirone_private.create_profile() from public, anon, authenticated;
create trigger shirone_signup_profile after insert on auth.users for each row execute function shirone_private.create_profile();
insert into public.shirone_profiles(id) select id from auth.users on conflict do nothing;
alter table public.shirone_profiles enable row level security;
revoke all on public.shirone_profiles from anon, authenticated;
grant select on public.shirone_profiles to authenticated;
grant update(role) on public.shirone_profiles to authenticated;
create policy profile_read on public.shirone_profiles for select to authenticated using(id=(select auth.uid()) or (select shirone_private.current_role()) in ('owner','admin'));
create policy owner_assign on public.shirone_profiles for update to authenticated using((select shirone_private.current_role())='owner' and id<>(select auth.uid()) and role<>'owner') with check((select shirone_private.current_role())='owner' and id<>(select auth.uid()) and role in ('admin','editor','student'));
create table public.shirone_questions (
 id uuid primary key default gen_random_uuid(),
 subject text not null check(length(trim(subject)) between 1 and 100),
 topic text not null default '' check(length(topic)<=150),
 prompt text not null check(length(trim(prompt)) between 1 and 20000),
 options text[] not null check(cardinality(options) between 2 and 5 and array_ndims(options)=1 and array_position(options,null) is null),
 answer integer not null check(answer>=1 and answer<=cardinality(options)),
 explanation text not null default '',
 source text not null check(length(trim(source))>0),
 status text not null default 'draft' check(status in ('draft','published','archived')),
 created_by uuid references auth.users(id) on delete set null default auth.uid(),
 created_at timestamptz not null default now()
);
alter table public.shirone_questions enable row level security;
revoke all on public.shirone_questions from anon, authenticated;
grant select on public.shirone_questions to authenticated;
grant insert(subject,topic,prompt,options,answer,explanation,source,status), update(subject,topic,prompt,options,answer,explanation,source,status) on public.shirone_questions to authenticated;
create policy questions_read on public.shirone_questions for select to authenticated using(status='published' or (select shirone_private.current_role()) in ('owner','admin','editor'));
create policy questions_add on public.shirone_questions for insert to authenticated with check((select shirone_private.current_role()) in ('owner','admin','editor') and created_by=(select auth.uid()) and ((select shirone_private.current_role()) in ('owner','admin') or status='draft'));
create policy questions_edit on public.shirone_questions for update to authenticated using((select shirone_private.current_role()) in ('owner','admin') or ((select shirone_private.current_role())='editor' and created_by=(select auth.uid()) and status='draft')) with check((select shirone_private.current_role()) in ('owner','admin') or ((select shirone_private.current_role())='editor' and created_by=(select auth.uid()) and status='draft'));
create table public.shirone_attempts (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
 question_id uuid not null references public.shirone_questions(id),
 choice integer not null check(choice between 1 and 5),
 created_at timestamptz not null default now()
);
alter table public.shirone_attempts enable row level security;
revoke all on public.shirone_attempts from anon, authenticated;
grant select on public.shirone_attempts to authenticated;
grant insert(question_id,choice) on public.shirone_attempts to authenticated;
create policy attempts_read on public.shirone_attempts for select to authenticated using(user_id=(select auth.uid()));
create policy attempts_insert on public.shirone_attempts for insert to authenticated with check(user_id=(select auth.uid()) and exists(select 1 from public.shirone_questions q where q.id=question_id and q.status='published' and choice<=cardinality(q.options)));
create index shirone_questions_status_subject on public.shirone_questions(status,subject);
create index shirone_attempts_user_time on public.shirone_attempts(user_id,created_at desc);
commit;
-- Bootstrap owner AFTER verified signup: manually update by verified UUID in SQL editor.
-- update public.shirone_profiles set role='owner' where id='<verified-auth-uuid>';
-- No real exam integrity: authenticated learners can inspect the published answer key.
-- Validate RLS as anon, student, editor, admin, owner before enabling signups.
