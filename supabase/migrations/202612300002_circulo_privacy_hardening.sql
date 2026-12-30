-- Tighten block enforcement, make connection identity immutable, and add private avatars.
alter table public.profiles add column if not exists avatar_path text;

create or replace function public.protect_connection_identity()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.user_a is distinct from old.user_a
     or new.user_b is distinct from old.user_b
     or new.requested_by is distinct from old.requested_by then
    raise exception 'Connection participants and requester are immutable';
  end if;
  return new;
end;
$$;
drop trigger if exists connections_protect_identity on public.connections;
create trigger connections_protect_identity before update on public.connections
for each row execute function public.protect_connection_identity();

drop policy if exists "blocks_owner_read" on public.blocks;
create policy "blocks_participants_read" on public.blocks
for select to authenticated
using (blocker_id = (select auth.uid()) or blocked_id = (select auth.uid()));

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

drop policy if exists "messages_read_accepted_participants" on public.messages;
create policy "messages_read_accepted_participants" on public.messages
for select to authenticated
using (
  exists (
    select 1 from public.connections c
    where c.id = connection_id and c.status = 'accepted'
      and (select auth.uid()) in (c.user_a,c.user_b)
      and not exists (
        select 1 from public.blocks b
        where (b.blocker_id = c.user_a and b.blocked_id = c.user_b)
           or (b.blocker_id = c.user_b and b.blocked_id = c.user_a)
      )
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
      and not exists (
        select 1 from public.blocks b
        where (b.blocker_id = c.user_a and b.blocked_id = c.user_b)
           or (b.blocker_id = c.user_b and b.blocked_id = c.user_a)
      )
  )
);
