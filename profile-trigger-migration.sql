-- Run once AFTER the existing OMNHS Connect schema is installed.
-- Creates a pending student profile automatically when a new Auth user signs up.
-- Roles and approval status are never accepted from client-controlled metadata.
create or replace function public.handle_new_omnhs_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, role, approval_status)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), split_part(new.email, '@', 1)),
    'student'::public.app_role,
    'pending'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_omnhs on auth.users;
create trigger on_auth_user_created_omnhs
after insert on auth.users
for each row execute procedure public.handle_new_omnhs_user();
