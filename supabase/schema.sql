-- Base Mesit. À exécuter en une fois dans Supabase : SQL Editor, New query, Run.
-- Peut être relancé sans perdre de données.
--
-- Les tables reprennent celles de l'app (lib/data/database.dart), avec en plus :
--   user_id  : propriétaire de la ligne, seul à pouvoir la lire et l'écrire
--   revision : ordre d'arrivée, pour ne télécharger que les nouveautés

create table if not exists public.photos (
  id text not null,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  file_name text not null,
  remote_path text
);

create table if not exists public.habits (
  id text not null,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  name text not null,
  photo_key text not null,
  custom_photo_id text,
  category text not null,
  accent_color bigint not null,
  tracking_type text not null,
  unit text not null default '',
  step double precision not null default 1,
  note text not null default '',
  sort_order integer not null default 0,
  start_day text not null,
  archived_at bigint
);

create table if not exists public.habit_rules (
  id text not null,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  habit_id text not null,
  from_day text not null,
  frequency text not null,
  weekdays_mask integer not null default 127,
  times_per_week integer not null default 7,
  target double precision not null default 1
);

create table if not exists public.entries (
  id text not null,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  habit_id text not null,
  day text not null,
  kind text not null,
  amount double precision not null default 0
);

create table if not exists public.reminders (
  id text not null,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  habit_id text not null,
  minute_of_day integer not null,
  weekdays_mask integer not null default 127,
  enabled smallint not null default 1
);

create sequence if not exists public.mesit_revision;
revoke all on sequence public.mesit_revision from public, anon, authenticated;

-- Garde la version la plus récente et numérote chaque écriture acceptée.
create or replace function public.mesit_stamp() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' and new.updated_at <= old.updated_at then
    return null;
  end if;
  -- Une écriture à la fois par compte : sans ce verrou, un numéro plus petit
  -- pourrait apparaître après la lecture d'un plus grand, et être manqué.
  perform pg_advisory_xact_lock(hashtextextended(new.user_id::text, 0));
  new.revision := nextval('public.mesit_revision');
  return new;
end $$;
revoke all on function public.mesit_stamp() from public, anon, authenticated;

do $$
declare
  t text;
begin
  foreach t in array array['photos', 'habits', 'habit_rules', 'entries', 'reminders'] loop
    execute format(
      'alter table public.%I
         add column if not exists user_id uuid not null default auth.uid()
           references auth.users (id) on delete cascade,
         add column if not exists revision bigint not null default 0', t);
    if not exists (
      select from pg_constraint
      where conrelid = format('public.%I', t)::regclass and contype = 'p'
    ) then
      execute format('alter table public.%I add primary key (user_id, id)', t);
    end if;
    execute format(
      'create index if not exists %I on public.%I (user_id, revision)',
      t || '_revision', t);

    execute format('drop trigger if exists stamp on public.%I', t);
    execute format(
      'create trigger stamp before insert or update on public.%I
         for each row execute function public.mesit_stamp()', t);

    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists owner on public.%I', t);
    execute format(
      'create policy owner on public.%I for all to authenticated
         using (user_id = (select auth.uid()))
         with check (user_id = (select auth.uid()))', t);

    -- Pas de suppression : l'app marque les lignes avec deleted_at.
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('grant select, insert, update on public.%I to authenticated', t);
  end loop;
end $$;
