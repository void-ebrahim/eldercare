-- Applied to the dedicated Elder Care project as create_account_profiles.
-- Credentials and email verification are managed by Supabase Auth.
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null check (char_length(trim(full_name)) between 1 and 120),
  role text check (role in ('elder', 'caregiver')),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant insert (id, full_name) on public.profiles to authenticated;
grant update (full_name) on public.profiles to authenticated;

create policy profiles_select_own on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id);

create policy profiles_insert_own on public.profiles
  for insert to authenticated
  with check ((select auth.uid()) = id);

create policy profiles_update_own on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Roles gate access to care records and may only be selected once by the owner.
create or replace function public.care_set_profile_role(requested_role text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  updated_profile public.profiles;
begin
  if auth.uid() is null then
    raise insufficient_privilege using message = 'Authentication required';
  end if;
  if requested_role is null or requested_role not in ('elder', 'caregiver') then
    raise check_violation using message = 'Invalid profile role';
  end if;

  update public.profiles as p
  set role = requested_role
  where p.id = auth.uid() and p.role is null
  returning p.* into updated_profile;

  if not found then
    raise check_violation using message = 'Profile role is already set';
  end if;

  return jsonb_build_object(
    'id', updated_profile.id,
    'full_name', updated_profile.full_name,
    'role', updated_profile.role
  );
end;
$$;

revoke all on function public.care_set_profile_role(text) from public, anon;
grant execute on function public.care_set_profile_role(text) to authenticated;
