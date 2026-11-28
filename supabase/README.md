# Backend foundation — independent prototype

The `supabase/schema.sql` file defines the initial PostgreSQL data model and row-level security (RLS) policies for a test environment.

## Included
- Staff profiles with four roles: administrator, underwriter, claims officer and finance officer.
- Application records and internal notes.
- Policy register.
- Claims register.
- Finance entries and reconciliation status.
- Append-only-by-policy audit event table (the application should never offer update/delete operations for audit events).
- RLS policies that restrict access by authenticated role.

## Important status
This repository is still a front-end demonstration until a Supabase project is deliberately connected and tested. Adding the SQL file does **not** create a live database, staff login, document storage, payment integration or production security by itself.

Do not enter real member, applicant, policy, banking, identity or claims information into the static demo.

## Test setup (developer / project owner)
1. Create a dedicated Supabase project for development, not a production insurer environment.
2. Review `supabase/schema.sql` with a qualified database/security developer.
3. Run the SQL in the Supabase SQL Editor.
4. Create the first administrator using Supabase Auth, then insert that user's profile from the trusted SQL Editor/server-side environment. Never let a public sign-up form choose its own role.
5. Configure the app with the Supabase project URL and the **publishable/anon** key only. Never place the service-role key in browser JavaScript or commit secrets to GitHub.
6. Test every role with separate accounts and verify that RLS blocks unauthorised reads and writes, including direct API requests.
7. Add server-side validation, secure file storage policies, backups, monitoring, retention rules and a reviewed audit process before any real deployment.

## Workflow / regulatory boundary
The statuses and tables are workflow scaffolding only. They do not grant underwriting, policy-issuing, claims-settlement or financial authority. Any approval, repudiation, policy activation or benefit payment must remain subject to the actual authorised insurer/intermediary's agreements, controls and decisions.

This project is independently developed and is not an official Sanlam platform, does not use Sanlam proprietary systems, and is not endorsed by or affiliated with Sanlam.
