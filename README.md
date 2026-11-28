# SANLAM UNDERWRITER — Independent Demonstration Portal

A responsive front-end prototype for an insurance administration workflow, with role-specific workspaces for administrators, underwriters, claims officers and finance officers.

> **Important:** This is an independently developed demonstration project. It is not an official Sanlam product, is not affiliated with or endorsed by Sanlam, and does not provide insurer authority, underwriting approval, policy issuance or claim settlement. The project name is a working label only. Do not use Sanlam logos, trademarks or branding in a live commercial deployment without permission.

## Features in this prototype
- Dashboard overview with illustrative KPIs and charts
- Role-view switcher for four staff roles
- Application, member and claims registers
- Add demo applications, members, claims and premium transactions
- Searchable register tables and CSV export
- Finance, policy, reporting, staff and audit sections
- Responsive desktop and mobile layout

## Run locally
Open `index.html` in a modern browser. No build step or package installation is required.

## GitHub Pages
1. Open repository **Settings → Pages**.
2. Under **Build and deployment**, choose **Deploy from a branch**.
3. Select branch `main` and folder `/ (root)`, then Save.
4. Wait for the Pages deployment and open the published URL shown in Settings → Pages.

## Demo access
The prototype starts in an administrator view. Use the role selector in the top bar to preview the Underwriter, Claims Officer and Finance Officer workspaces. This is a UI demonstration only; the role selector is not authentication or access control.

## Before any production use
This static prototype stores data only in the current browser session and has no secure server, database, authentication, encryption, backup or payment integration. Do not enter real personal, identity, medical, financial or policyholder information. A production system requires a properly secured backend, server-enforced role-based permissions, audit integrity, secure document storage, tested backups, privacy and security assessments, POPIA compliance, and documented authorisation from the relevant insurer and regulators/intermediaries. Underwriting, policy and claims decisions must remain with appropriately authorised personnel and entities.

## Supabase staff sign-in setup

The frontend now uses Supabase Auth for email/password staff sign-in and reads the signed-in user's role from `public.profiles`. The browser contains only the Supabase project URL and publishable key; never add a service-role key or database password to this repository.

1. In Supabase, open **SQL Editor** and run `supabase/schema.sql` if you have not already done so.
2. Open **Authentication → Users** and create the first staff user (disable public sign-ups in Auth settings).
3. Copy that user's UUID from the Users page.
4. In SQL Editor, provision the first administrator profile, replacing the example UUID and name:

   ```sql
   insert into public.profiles (id, full_name, role, active)
   values ('PASTE-AUTH-USER-UUID-HERE', 'System Administrator', 'administrator', true);
   ```

5. Open the published website and sign in with that user's email and password.
6. The administrator can provision additional staff users in Supabase Auth, then insert their matching profile rows with one of these roles: `underwriter`, `claims_officer`, or `finance_officer`.

**Current integration boundary:** Supabase is currently used for authentication and staff-role lookup only. The application, member, policy, claims and finance screens still display fictional in-browser demonstration records; create forms do not yet write those records to Supabase. The role-based navigation is a user-interface convenience, not a substitute for database Row Level Security. Have the schema and policies independently security-reviewed before any real data or operational use.
