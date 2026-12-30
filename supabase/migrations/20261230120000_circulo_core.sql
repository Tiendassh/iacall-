create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null check (char_length(display_name) between 1 and 40),
 bio text not null default '' check (char_length(bio)<=500),
 interests text[] not null default '{}',
 discoverable boolean not null default false,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
create policy "profiles_select_discoverable_or_self" on public.profiles for select to authenticated using (id=(select auth.uid()) or discoverable=true);
create policy "profiles_insert_self" on public.profiles for insert to authenticated with check (id=(select auth.uid()));
create policy "profiles_update_self" on public.profiles for update to authenticated using (id=(select auth.uid())) with check (id=(select auth.uid()));
grant select,insert,update on public.profiles to authenticated;
create table if not exists public.interest_signals (
 id uuid primary key default gen_random_uuid(), from_user_id uuid not null references public.profiles(id) on delete cascade,
 to_user_id uuid not null references public.profiles(id) on delete cascade,
 status text not null default 'pending' check(status in ('pending','accepted','declined')),
 created_at timestamptz not null default now(), unique(from_user_id,to_user_id), check(from_user_id<>to_user_id)
);
alter table public.interest_signals enable row level security;
create policy "interest_read_participant" on public.interest_signals for select to authenticated using(from_user_id=(select auth.uid()) or to_user_id=(select auth.uid()));
create policy "interest_send_self" on public.interest_signals for insert to authenticated with check(from_user_id=(select auth.uid()) and to_user_id<>(select auth.uid()));
create policy "interest_recipient_update" on public.interest_signals for update to authenticated using(to_user_id=(select auth.uid())) with check(to_user_id=(select auth.uid()) and status in ('accepted','declined'));
grant select,insert,update on public.interest_signals to authenticated;
create table if not exists public.connections (
 id uuid primary key default gen_random_uuid(), user_a uuid not null references public.profiles(id) on delete cascade,
 user_b uuid not null references public.profiles(id) on delete cascade, created_at timestamptz not null default now(),
 unique(user_a,user_b), check(user_a<user_b)
);
alter table public.connections enable row level security;
create policy "connections_read_member" on public.connections for select to authenticated using((select auth.uid()) in(user_a,user_b));
create policy "connections_create_mutual" on public.connections for insert to authenticated with check(
 (select auth.uid()) in(user_a,user_b)
 and exists(select 1 from public.interest_signals i
   where i.from_user_id=user_a and i.to_user_id=user_b and i.status='accepted' and i.to_user_id=(select auth.uid()))
 or exists(select 1 from public.interest_signals i
   where i.from_user_id=user_b and i.to_user_id=user_a and i.status='accepted' and i.to_user_id=(select auth.uid()))
);
grant select,insert on public.connections to authenticated;
create table if not exists public.messages (
 id uuid primary key default gen_random_uuid(), connection_id uuid not null references public.connections(id) on delete cascade,
 sender_id uuid not null references public.profiles(id) on delete cascade,
 content text not null check(char_length(content) between 1 and 2000), created_at timestamptz not null default now()
);
create index if not exists messages_connection_created_idx on public.messages(connection_id,created_at);
alter table public.messages enable row level security;
create policy "messages_read_connection_member" on public.messages for select to authenticated using(
 exists(select 1 from public.connections c where c.id=connection_id and (select auth.uid()) in(c.user_a,c.user_b))
);
create policy "messages_send_connection_member" on public.messages for insert to authenticated with check(
 sender_id=(select auth.uid()) and exists(select 1 from public.connections c where c.id=connection_id and (select auth.uid()) in(c.user_a,c.user_b))
);
grant select,insert on public.messages to authenticated;
do $$ begin alter publication supabase_realtime add table public.messages; exception when duplicate_object then null; when undefined_object then null; end $$;
