# OMNHS Connect — refreshed UI + production starter

## What is included
- `index.html`: refreshed responsive portal design based on your uploaded prototype; redesigned resource/office folders, cleaner dashboard, mobile navigation, and preview-mode warning.
- `supabase/schema.sql`: starter database tables and row-level security policies.
- `supabase/portal-backend-migration.sql`: additive migration for Lost & Found and Donations, plus removal of an unsafe profile self-update policy.
- `supabase/functions/verify-staff-invite/index.ts`: server-side, single-use staff invitation verification after email sign-in.
- `.env.example`: public frontend configuration placeholders.

## Important status
This is **not yet a live production website**. The HTML is still a browser-only preview for the existing features; the Supabase schema and Edge Function are starter backend files and are not connected to this page yet. Do not use real student data, passwords, or confidential reports in the preview. Production deployment requires an authorized school-owned Supabase/hosting project, email configuration, storage policies, final security review, and school approval.

## Recommended setup
1. Create a Supabase project under an account controlled by the school/project owner.
2. Run `supabase/schema.sql` in the Supabase SQL Editor. Review the policies with the school's data-protection/ICT representative before using real student data.
3. Configure Supabase Auth for email OTP/magic-link. Accept school and personal email addresses, but keep personal-email student profiles pending until the school verifies enrollment.
4. Deploy the `verify-staff-invite` Edge Function. Add `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, and a long random `STAFF_CODE_PEPPER` as Supabase function secrets. Never place service-role credentials in HTML, JavaScript, GitHub, or `.env` files shipped to browsers.
5. Create staff invitations individually from a trusted admin workflow. Store only `SHA-256(pepper + ':' + code)` in `staff_invites.code_hash`; set expiry and bind each invite to the staff member's email.
6. Add Storage buckets and policies for attachments, resource moderation, audit logging, and restricted guidance/security records. The starter schema intentionally calls out these remaining launch requirements.
7. The current refreshed build now reads/writes reports, office requests, Lost & Found posts, donation posts, learning-resource records, and announcements through Supabase. Run `supabase/portal-backend-migration.sql` after the starter schema. File uploads, comments/reactions, hotline editing, developer profiles, useful links, and video gallery are not yet cloud-synchronized; do not treat those as production features until separately integrated.
8. Deploy the frontend to Cloudflare Pages or Vercel with HTTPS, then test phone/tablet/desktop, access roles, RLS, and backup/restore.

## Account and access design
- Students: school or personal email can request a one-time email verification. Personal email alone does not prove school enrollment; keep the profile pending until approved/roster-verified.
- Staff: email verification plus a per-person, expiring, single-use invitation code checked by the Edge Function. Do not use shared department codes.
- Roles: student, teacher, guidance, registrar, security, maintenance, admin. Assign roles only on the server.

## Before public launch
Have OMNHS authorize the portal, confirm who owns/maintains it, approve official hotline numbers and school logo usage, publish a privacy notice/retention policy, and review student-data handling under applicable school and Philippine privacy requirements.
