-- The saved profile (Stage 2).
--
-- Four private tables hold what the app believes about a user. No role of
-- the Data API can touch them directly: row-level security is on, and no
-- policy and no grant opens them. The app reads and writes through the
-- three functions at the end of this file. Each one works only on the rows
-- of the caller (auth.uid()) and never takes a user id from the request.
--
-- People who have not signed in with Google or Apple are anonymous users.
-- They hold the role "authenticated" too, so the functions work for them.

create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  language text check (char_length(language) <= 16),
  home_city text check (char_length(home_city) <= 80),
  summary text check (char_length(summary) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.profiles is
  'One row per user with a saved profile. Deleting the row deletes the whole profile.';

-- One thing the app believes, for example key "interest", value "games_tech".
create table public.profile_signals (
  user_id uuid not null references public.profiles (user_id) on delete cascade,
  ord integer not null,
  key text not null check (char_length(key) between 1 and 60),
  value text not null check (char_length(value) between 1 and 200),
  weight double precision not null check (weight >= 0 and weight <= 3),
  source text not null
    check (source in ('quiz', 'follow_up', 'feedback', 'checkin', 'rpg_tasks')),
  updated_at timestamptz not null,
  primary key (user_id, key, value)
);

-- A sentence the user wrote or reworded by hand.
create table public.profile_notes (
  user_id uuid not null references public.profiles (user_id) on delete cascade,
  ord integer not null,
  id text not null check (char_length(id) between 1 and 80),
  body text not null check (char_length(body) between 1 and 1000),
  replaces_key text check (char_length(replaces_key) between 1 and 60),
  updated_at timestamptz not null,
  primary key (user_id, id)
);

-- At most one note rewords a given signal key.
create unique index profile_notes_one_per_key
  on public.profile_notes (user_id, replaces_key)
  where replaces_key is not null;

-- Quiz questions the user has already answered or skipped.
create table public.profile_questions (
  user_id uuid not null references public.profiles (user_id) on delete cascade,
  question_id text not null check (char_length(question_id) between 1 and 60),
  asked_at timestamptz not null default now(),
  primary key (user_id, question_id)
);

alter table public.profiles enable row level security;
alter table public.profile_signals enable row level security;
alter table public.profile_notes enable row level security;
alter table public.profile_questions enable row level security;

revoke all on table
  public.profiles,
  public.profile_signals,
  public.profile_notes,
  public.profile_questions
from anon, authenticated;

-- The caller's profile as one JSON object, or null when none is saved.
create function public.load_profile()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
begin
  if uid is null then
    raise exception 'Not signed in.' using errcode = '28000';
  end if;
  if not exists (select 1 from public.profiles p where p.user_id = uid) then
    return null;
  end if;
  return jsonb_build_object(
    'signals', (
      select coalesce(
        jsonb_agg(
          jsonb_build_object(
            'key', s.key,
            'value', s.value,
            'weight', s.weight,
            'source', s.source,
            'updated_at', s.updated_at
          )
          order by s.ord
        ),
        '[]'::jsonb
      )
      from public.profile_signals s
      where s.user_id = uid
    ),
    'notes', (
      select coalesce(
        jsonb_agg(
          jsonb_build_object(
            'id', n.id,
            'text', n.body,
            'replaces_key', n.replaces_key,
            'updated_at', n.updated_at
          )
          order by n.ord
        ),
        '[]'::jsonb
      )
      from public.profile_notes n
      where n.user_id = uid
    ),
    'asked', (
      select coalesce(jsonb_agg(q.question_id order by q.question_id), '[]'::jsonb)
      from public.profile_questions q
      where q.user_id = uid
    )
  );
end;
$$;

-- Replaces the caller's profile with the one given, all or nothing.
-- The shape is the one load_profile returns.
create function public.save_profile(p jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  new_signals jsonb := coalesce(p -> 'signals', '[]'::jsonb);
  new_notes jsonb := coalesce(p -> 'notes', '[]'::jsonb);
  new_asked jsonb := coalesce(p -> 'asked', '[]'::jsonb);
begin
  if uid is null then
    raise exception 'Not signed in.' using errcode = '28000';
  end if;
  if jsonb_typeof(p) is distinct from 'object'
    or jsonb_typeof(new_signals) <> 'array'
    or jsonb_typeof(new_notes) <> 'array'
    or jsonb_typeof(new_asked) <> 'array' then
    raise exception 'The profile has the wrong shape.' using errcode = '22023';
  end if;
  -- Far above what the app produces; keeps one account from filling the database.
  if jsonb_array_length(new_signals) > 300
    or jsonb_array_length(new_notes) > 100
    or jsonb_array_length(new_asked) > 200 then
    raise exception 'The profile is too large.' using errcode = '54000';
  end if;

  insert into public.profiles (user_id)
  values (uid)
  on conflict (user_id) do update set updated_at = now();

  delete from public.profile_signals s where s.user_id = uid;
  insert into public.profile_signals
    (user_id, ord, key, value, weight, source, updated_at)
  select
    uid,
    t.ord,
    t.item ->> 'key',
    t.item ->> 'value',
    (t.item ->> 'weight')::double precision,
    t.item ->> 'source',
    (t.item ->> 'updated_at')::timestamptz
  from jsonb_array_elements(new_signals) with ordinality as t (item, ord);

  delete from public.profile_notes n where n.user_id = uid;
  insert into public.profile_notes
    (user_id, ord, id, body, replaces_key, updated_at)
  select
    uid,
    t.ord,
    t.item ->> 'id',
    t.item ->> 'text',
    t.item ->> 'replaces_key',
    (t.item ->> 'updated_at')::timestamptz
  from jsonb_array_elements(new_notes) with ordinality as t (item, ord);

  -- Questions keep the time they were first asked.
  delete from public.profile_questions q
  where q.user_id = uid
    and not exists (
      select 1
      from jsonb_array_elements_text(new_asked) as a (question_id)
      where a.question_id = q.question_id
    );
  insert into public.profile_questions (user_id, question_id)
  select uid, a.question_id
  from jsonb_array_elements_text(new_asked) as a (question_id)
  on conflict do nothing;
end;
$$;

-- Deletes the caller's profile for good. The account itself stays; the
-- delete-account function removes that.
create function public.delete_my_data()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
begin
  if uid is null then
    raise exception 'Not signed in.' using errcode = '28000';
  end if;
  delete from public.profiles p where p.user_id = uid;
end;
$$;

-- Postgres lets every role run a new function. Only signed-in users may.
revoke execute on function public.load_profile() from public, anon;
revoke execute on function public.save_profile(jsonb) from public, anon;
revoke execute on function public.delete_my_data() from public, anon;

grant execute on function public.load_profile() to authenticated, service_role;
grant execute on function public.save_profile(jsonb) to authenticated, service_role;
grant execute on function public.delete_my_data() to authenticated, service_role;
