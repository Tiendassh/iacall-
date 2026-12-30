-- Close consent and profile-visibility edge cases found during review.
drop policy if exists "profiles_read_self_or_approved" on public.profiles;
create policy "profiles_read_self_or_approved" on public.profiles
for select to authenticated
using (
  id = (select auth.uid()) or
  (
    moderation_status = 'active' and age_verified_at is not null
    and not exists (
      select 1 from public.blocks b
      where (b.blocker_id = (select auth.uid()) and b.blocked_id = id)
         or (b.blocker_id = id and b.blocked_id = (select auth.uid()))
    )
  )
);

drop policy if exists "connections_create_requester" on public.connections;
create policy "connections_create_requester" on public.connections
for insert to authenticated
with check (
  status = 'pending' and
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

drop policy if exists "reports_submit_self" on public.reports;
create policy "reports_submit_self" on public.reports
for insert to authenticated
with check (
  reporter_id = (select auth.uid()) and
  reporter_id <> reported_user_id and
  status = 'open'
);
