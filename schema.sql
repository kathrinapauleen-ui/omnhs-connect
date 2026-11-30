-- OMNHS Connect production starter schema
-- Run in Supabase SQL Editor after creating a project.
create extension if not exists pgcrypto;

create type public.app_role as enum ('student','teacher','guidance','registrar','security','maintenance','admin');
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role public.app_role not null default 'student',
  approval_status text not null default 'pending' check (approval_status in ('pending','approved','rejected','suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.staff_invites (
  id uuid primary key default gen_random_uuid(),
  email text not null,
  role public.app_role not null check (role <> 'student'),
  code_hash text not null,
  expires_at timestamptz not null,
  redeemed_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles(id)
);
create table public.campus_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid references public.profiles(id),
  category text not null,
  title text not null,
  location text not null,
  urgency text not null default 'Normal',
  description text not null,
  is_anonymous boolean not null default false,
  is_confidential boolean not null default false,
  assigned_role public.app_role,
  status text not null default 'Pending',
  created_at timestamptz not null default now()
);
create table public.office_requests (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references public.profiles(id),
  office public.app_role not null,
  request_type text not null,
  description text not null,
  preferred_date date,
  is_confidential boolean not null default false,
  status text not null default 'Submitted',
  created_at timestamptz not null default now()
);
create table public.learning_resources (
  id uuid primary key default gen_random_uuid(),
  uploader_id uuid not null references public.profiles(id),
  title text not null,
  material_type text not null,
  grade_level text not null,
  subject text not null,
  track text,
  description text,
  storage_path text,
  moderation_status text not null default 'pending' check (moderation_status in ('pending','approved','rejected')),
  created_at timestamptz not null default now()
);
create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id),
  title text not null,
  body text not null,
  published boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.hotlines (
  id uuid primary key default gen_random_uuid(),
  label text not null,
  phone_number text not null,
  is_published boolean not null default false,
  updated_by uuid references public.profiles(id),
  updated_at timestamptz not null default now()
);

create or replace function public.current_role() returns public.app_role
language sql stable security definer set search_path = public
as $$ select role from public.profiles where id = auth.uid() and approval_status = 'approved' $$;
create or replace function public.is_approved() returns boolean
language sql stable security definer set search_path = public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and approval_status='approved') $$;

alter table public.profiles enable row level security;
alter table public.staff_invites enable row level security;
alter table public.campus_reports enable row level security;
alter table public.office_requests enable row level security;
alter table public.learning_resources enable row level security;
alter table public.announcements enable row level security;
alter table public.hotlines enable row level security;

-- Profiles: users can view/update only their own non-role fields. Role assignment is server-side.
create policy "read own profile" on public.profiles for select to authenticated using (id=auth.uid());
create policy "update own name" on public.profiles for update to authenticated using (id=auth.uid()) with check (id=auth.uid() and role = (select p.role from public.profiles p where p.id=auth.uid()));
-- Reports: approved users may submit; reporters and assigned staff may read; admin can read all.
create policy "approved users submit reports" on public.campus_reports for insert to authenticated with check (reporter_id=auth.uid() and public.is_approved());
create policy "read permitted reports" on public.campus_reports for select to authenticated using (public.current_role()='admin' or reporter_id=auth.uid() or (not is_confidential and assigned_role is null) or assigned_role=public.current_role());
create policy "assigned staff update reports" on public.campus_reports for update to authenticated using (public.current_role()='admin' or assigned_role=public.current_role()) with check (public.current_role()='admin' or assigned_role=public.current_role());
-- Requests: requester and assigned office/admin only.
create policy "approved users create requests" on public.office_requests for insert to authenticated with check (requester_id=auth.uid() and public.is_approved());
create policy "read own or assigned requests" on public.office_requests for select to authenticated using (requester_id=auth.uid() or public.current_role()='admin' or office=public.current_role());
create policy "assigned office updates requests" on public.office_requests for update to authenticated using (public.current_role()='admin' or office=public.current_role()) with check (public.current_role()='admin' or office=public.current_role());
-- Resources: approved uploads; public listing only after moderation.
create policy "approved users upload resources" on public.learning_resources for insert to authenticated with check (uploader_id=auth.uid() and public.is_approved());
create policy "approved resources visible" on public.learning_resources for select to authenticated using (moderation_status='approved' or uploader_id=auth.uid() or public.current_role()='admin');
create policy "admins moderate resources" on public.learning_resources for update to authenticated using (public.current_role()='admin') with check (public.current_role()='admin');
-- Announcements and hotlines are visible only when published; admin manages.
create policy "published announcements visible" on public.announcements for select to authenticated using (published or author_id=auth.uid() or public.current_role()='admin');
create policy "staff create announcements" on public.announcements for insert to authenticated with check (author_id=auth.uid() and public.current_role() in ('teacher','admin'));
create policy "admins manage announcements" on public.announcements for all to authenticated using (public.current_role()='admin') with check (public.current_role()='admin');
create policy "published hotlines visible" on public.hotlines for select to authenticated using (is_published or public.current_role()='admin');
create policy "admins manage hotlines" on public.hotlines for all to authenticated using (public.current_role()='admin') with check (public.current_role()='admin');
-- staff_invites intentionally has NO client policies. Only Edge Functions using server credentials may access it.

-- Important next steps: add storage bucket policies, trigger to create pending student profiles,
-- secure role provisioning, audit logs, and stricter confidential-report assignment rules before launch.
