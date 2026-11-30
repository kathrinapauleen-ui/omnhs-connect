-- OMNHS Connect: additional tables for Lost & Found and Donations.
-- Run this AFTER schema.sql and profile-trigger-migration.sql in the new Supabase project.
-- This migration is additive; it does not drop or overwrite existing records.

-- Add the General Services office value used by the portal's office-request folder.
alter type public.app_role add value if not exists 'general_services';

-- Remove the old broad profile-update policy: it could allow a user to self-approve.
drop policy if exists "update own name" on public.profiles;

create table if not exists public.lost_found_posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  post_type text not null check (post_type in ('Lost','Found')),
  item_name text not null,
  location text not null,
  event_date date,
  description text not null,
  status text not null default 'Published' check (status in ('Published','Resolved','Archived')),
  created_at timestamptz not null default now()
);

create table if not exists public.donation_posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  post_type text not null check (post_type in ('Offering a donation','Requesting assistance')),
  category text not null,
  title text not null,
  description text not null,
  status text not null default 'Pending' check (status in ('Pending','Approved','Completed','Rejected')),
  created_at timestamptz not null default now()
);

alter table public.lost_found_posts enable row level security;
alter table public.donation_posts enable row level security;

-- Drop only these migration-owned policies so the script can safely be rerun.
drop policy if exists "approved users read lost found" on public.lost_found_posts;
drop policy if exists "approved users create own lost found" on public.lost_found_posts;
drop policy if exists "authors and admins update lost found" on public.lost_found_posts;
drop policy if exists "admins update lost found" on public.lost_found_posts;
drop policy if exists "approved users read donations" on public.donation_posts;
drop policy if exists "approved users create own donations" on public.donation_posts;
drop policy if exists "authors and admins update donations" on public.donation_posts;
drop policy if exists "admins update donations" on public.donation_posts;

create policy "approved users read lost found"
on public.lost_found_posts for select to authenticated
using (public.is_approved());
create policy "approved users create own lost found"
on public.lost_found_posts for insert to authenticated
with check (author_id = auth.uid() and public.is_approved());
create policy "admins update lost found"
on public.lost_found_posts for update to authenticated
using (public.current_role() = 'admin')
with check (public.current_role() = 'admin');

create policy "approved users read donations"
on public.donation_posts for select to authenticated
using (public.is_approved());
create policy "approved users create own donations"
on public.donation_posts for insert to authenticated
with check (author_id = auth.uid() and public.is_approved());
create policy "admins update donations"
on public.donation_posts for update to authenticated
using (public.current_role() = 'admin')
with check (public.current_role() = 'admin');

-- Files, reactions, comments, and persistent hotline administration are intentionally
-- not enabled by this migration. Configure private Supabase Storage and their policies
-- before accepting uploads or confidential attachments.
