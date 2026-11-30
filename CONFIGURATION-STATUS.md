# OMNHS Connect — integration status

## Connected in this package
- Supabase project URL and browser-safe publishable key are configured.
- Student email/password sign-up and sign-in use Supabase Auth.
- Session restoration and sign-out use Supabase Auth.
- Student profile lookup is performed against `public.profiles`.
- New student accounts are assigned the `pending` status by the supplied SQL trigger migration; users cannot choose their own role or approval status.
- Only profiles with `approval_status = 'approved'` enter the portal UI.

## Required before testing student registration
1. In Supabase SQL Editor, run `supabase/profile-trigger-migration.sql` once. This is an additional migration; it does not recreate the existing tables.
2. In Authentication → URL Configuration, set the Site URL to the deployed HTTPS site URL. For local testing, add the local URL to Redirect URLs.
3. In Authentication → Providers → Email, keep email confirmations enabled.
4. Test with a non-sensitive test account. Confirm its profile appears as `pending` in `public.profiles`.
5. A trusted school administrator must approve the profile through a secured admin workflow. Do not manually grant admin/staff roles to students.

## Not yet production-enabled
The existing portal's reports, requests, lost-and-found, donations, resources, announcements, hotlines, comments, and attachments still use browser-local demo storage. They are NOT synchronized to Supabase yet. Staff invitation verification, Storage buckets/policies, moderation workflow, audit logs, privacy notice, school authorization, and security review are also still required. Do not use real student data or launch publicly yet.
