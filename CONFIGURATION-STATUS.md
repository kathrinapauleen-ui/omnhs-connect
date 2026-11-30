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


## Updated frontend integration in this revision
- Reads/writes campus reports, office requests, Lost & Found, donations, learning-resource records, and announcements through Supabase after approved sign-in.
- Staff report/request status changes are written to Supabase.
- Removed the broad profile self-update policy in the additive migration because it could permit self-approval.
- Lost & Found and donation tables are added by `supabase/portal-backend-migration.sql`.
- Attachments are deliberately blocked in the form handlers until private Storage buckets and authorization policies are configured. Comments/reactions, hotline editing, developer profiles, useful links, and the video gallery remain browser-local and are not synchronized.
- This remains a staged integration, not a production-ready launch. Complete Storage, interactions, hotline administration, audit logging, staff-invite deployment, privacy review, and end-to-end RLS testing before real student data is used.
