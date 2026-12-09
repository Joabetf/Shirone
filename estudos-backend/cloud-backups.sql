-- Personal cloud backup; one bounded snapshot per account, explicit overwrite, no administrator access via API.
create table public.shirone_backups (
 user_id uuid primary key references auth.users(id) on delete cascade default auth.uid(),
 payload jsonb not null check (
  jsonb_typeof(payload)='object' and payload ?& array['version','exportedAt','subjects','sessions','settings']
  and jsonb_typeof(payload->'version')='number' and payload->>'version' in ('1','2','3','4')
  and jsonb_typeof(payload->'subjects')='array' and jsonb_typeof(payload->'sessions')='array'
  and jsonb_typeof(payload->'settings')='object'
  and octet_length(payload::text)<=524288
 ),
 revision bigint not null default 1 check(revision>0),
 updated_at timestamptz not null default now()
);
alter table public.shirone_backups enable row level security;
revoke all on public.shirone_backups from public,anon,authenticated;
grant select,delete on public.shirone_backups to authenticated;
grant insert(payload),update(payload) on public.shirone_backups to authenticated;
create policy backup_read on public.shirone_backups for select to authenticated using(user_id=(select auth.uid()));
create policy backup_add on public.shirone_backups for insert to authenticated with check(user_id=(select auth.uid()));
create policy backup_edit on public.shirone_backups for update to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));
create policy backup_delete on public.shirone_backups for delete to authenticated using(user_id=(select auth.uid()));
create function shirone_private.stamp_backup() returns trigger language plpgsql security invoker set search_path='' as $$
begin new.revision=old.revision+1;new.updated_at=clock_timestamp();return new;end $$;
revoke all on function shirone_private.stamp_backup() from public,anon,authenticated;
create trigger shirone_stamp_backup before update on public.shirone_backups for each row execute function shirone_private.stamp_backup();
create index shirone_attempts_question_idx on public.shirone_attempts(question_id);
create index shirone_questions_creator_idx on public.shirone_questions(created_by);
