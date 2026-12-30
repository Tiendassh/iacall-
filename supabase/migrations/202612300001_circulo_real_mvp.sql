-- CÍRCULO real MVP: private profiles, reciprocal connections and chat.
-- Apply only to a dedicated CÍRCULO Supabase project.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 2 and 48),
  age smallint not null check (age between 18 and 99),
  gender text not null check (gender in ('woman','man','nonbinary','other')),
  seeking_genders text[] not null default '{}',
  city text not null default '' check (char_length(city) <= 80),
  bio text not null default '' check (char_length(bio) <= 600),
  adult_attested_at timestamptz not null,
  age_verified_at timestamptz,
  moderation_status text not null default 'pending' check (moderation_status in ('pending','active','suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  genders text[] not null default '{woman}',
  min_age smallint not null default 18 check (min_age between 18 and 99),
  max_age smallint not null default 99 check (max_age between 18 and 99),
  city text not null default '' check (char_length(city) <= 80),
  updated_at timestamptz not null default now(),
  check (min_age <= max_age)
);

create table if not exists public.connections (
  id uuid primary key default gen_random_uuid(),
  user_a uuid not null references auth.users(id) on delete cascade,
  user_b uuid not null references auth.users(id) on delete cascade,
  requested_by uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','declined')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (user_a < user_b),
  check (requested_by = user_a or requested_by = user_b),
  unique (user_a,user_b)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  connection_id uuid not null references public.connections(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 4000),
  created_at timestamptz not null default now()
);
create index if not exists messages_connection_created_idx on public.messages(connection_id,created_at);

create table if not exists public.blocks (
  blocker_id uuid not null references auth.users(id) on delete cascade,
  blocked_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id,blocked_id),
  check (blocker_id <> blocked_id)
);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references auth.users(id) on delete cascade,
  reported_user_id uuid not null references auth.users(id) on delete cascade,
  reason text not null check (char_length(reason) between 8 and 1000),
  created_at timestamptz not null default now(),
  status text not null default 'open' check (status in ('open','reviewing','closed')),
  check (reporter_id <> reported_user_id)
);

create or replace function public.touch_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.protect_profile_review_fields()
returns trigger language plpgsql set search_path = '' as $$
begin
  if auth.uid() is not null and (
    new.moderation_status is distinct from old.moderation_status or
    new.age_verified_at is distinct from old.age_verified_at
  ) then
    raise exception 'Profile review fields can only be changed by an administrator';
  end if;
  if new.id is distinct from old.id then
    raise exception 'Profile owner cannot be changed';
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_touch_updated_at on public.profiles;
create trigger profiles_touch_updated_at before update on public.profiles
for each row execute function public.touch_updated_at();
drop trigger if exists profiles_protect_review_fields on public.profiles;
create trigger profiles_protect_review_fields before update on public.profiles
for each row execute function public.protect_profile_review_fields();
drop trigger if exists preferences_touch_updated_at on public.preferences;
create trigger preferences_touch_updated_at before update on public.preferences
for each row execute function public.touch_updated_at();
drop trigger if exists connections_touch_updated_at on public.connections;
create trigger connections_touch_updated_at before update on public.connections
for each row execute function public.touch_updated_at();

alter table public.profiles enable row level security;
alter table public.preferences enable row level security;
alter table public.connections enable row level security;
alter table public.messages enable row level security;
alter table public.blocks enable row level security;
alter table public.reports enable row level security;

drop policy if exists "profiles_read_self_or_approved" on public.profiles;
create policy "profiles_read_self_or_approved" on public.profiles
for select to authenticated
using (
  id = (select auth.uid()) or
  (moderation_status = 'active' and age_verified_at is not null)
);
drop policy if exists "profiles_insert_self_pending" on public.profiles;
create policy "profiles_insert_self_pending" on public.profiles
for insert to authenticated
with check (
  id = (select auth.uid()) and
  moderation_status = 'pending' and
  age_verified_at is null
);
drop policy if exists "profiles_update_self" on public.profiles;
create policy "profiles_update_self" on public.profiles
for update to authenticated
using (id = (select auth.uid()))
with check (id = (select auth.uid()));

drop policy if exists "preferences_owner_all" on public.preferences;
create policy "preferences_owner_all" on public.preferences
for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

drop policy if exists "connections_read_participants" on public.connections;
create policy "connections_read_participants" on public.connections
for select to authenticated
using ((select auth.uid()) in (user_a,user_b));
drop policy if exists "connections_create_requester" on public.connections;
create policy "connections_create_requester" on public.connections
for insert to authenticated
with check (
  requested_by = (select auth.uid()) and
  (select auth.uid()) in (user_a,user_b) and
  exists (
    select 1 from public.profiles p
    where p.id = case when user_a = (select auth.uid()) then user_b else user_a end
      and p.moderation_status = 'active' and p.age_verified_at is not null
  ) and
  not exists (
    select 1 from public.blocks b
    where (b.blocker_id = user_a and b.blocked_id = user_b)
       or (b.blocker_id = user_b and b.blocked_id = user_a)
  )
);
drop policy if exists "connections_recipient_respond" on public.connections;
create policy "connections_recipient_respond" on public.connections
for update to authenticated
using (requested_by <> (select auth.uid()) and (select auth.uid()) in (user_a,user_b) and status = 'pending')
with check (requested_by <> (select auth.uid()) and (select auth.uid()) in (user_a,user_b) and status in ('accepted','declined'));

drop policy if exists "messages_read_accepted_participants" on public.messages;
create policy "messages_read_accepted_participants" on public.messages
for select to authenticated
using (
  exists (
    select 1 from public.connections c
    where c.id = connection_id and c.status = 'accepted'
      and (select auth.uid()) in (c.user_a,c.user_b)
  )
);
drop policy if exists "messages_send_accepted_participants" on public.messages;
create policy "messages_send_accepted_participants" on public.messages
for insert to authenticated
with check (
  sender_id = (select auth.uid()) and
  exists (
    select 1 from public.connections c
    where c.id = connection_id and c.status = 'accepted'
      and (select auth.uid()) in (c.user_a,c.user_b)
  )
);

drop policy if exists "blocks_owner_read" on public.blocks;
create policy "blocks_owner_read" on public.blocks
for select to authenticated using (blocker_id = (select auth.uid()));
drop policy if exists "blocks_owner_create" on public.blocks;
create policy "blocks_owner_create" on public.blocks
for insert to authenticated with check (blocker_id = (select auth.uid()) and blocker_id <> blocked_id);
drop policy if exists "blocks_owner_delete" on public.blocks;
create policy "blocks_owner_delete" on public.blocks
for delete to authenticated using (blocker_id = (select auth.uid()));

drop policy if exists "reports_submit_self" on public.reports;
create policy "reports_submit_self" on public.reports
for insert to authenticated
with check (reporter_id = (select auth.uid()) and reporter_id <> reported_user_id);

grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.preferences to authenticated;
grant select, insert, update on public.connections to authenticated;
grant select, insert on public.messages to authenticated;
grant select, insert, delete on public.blocks to authenticated;
grant insert on public.reports to authenticated;

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('profile-avatars','profile-avatars',false,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

drop policy if exists "avatar_upload_own_folder" on storage.objects;
create policy "avatar_upload_own_folder" on storage.objects
for insert to authenticated
with check (bucket_id = 'profile-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "avatar_read_approved_profiles" on storage.objects;
create policy "avatar_read_approved_profiles" on storage.objects
for select to authenticated
using (
  bucket_id = 'profile-avatars' and (
    (storage.foldername(name))[1] = (select auth.uid())::text or
    exists (
      select 1 from public.profiles p
      where p.id::text = (storage.foldername(name))[1]
        and p.moderation_status = 'active' and p.age_verified_at is not null
    )
  )
);
drop policy if exists "avatar_update_own_folder" on storage.objects;
create policy "avatar_update_own_folder" on storage.objects
for update to authenticated
using (bucket_id = 'profile-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'profile-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "avatar_delete_own_folder" on storage.objects;
create policy "avatar_delete_own_folder" on storage.objects
for delete to authenticated
using (bucket_id = 'profile-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
end $$;
