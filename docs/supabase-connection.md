# Elder Care Supabase connection

## Scope

The app uses the dedicated Elder Care hosted project selected by the user.
Authentication, profiles, real care records and linking are connected. See
[ARCHITECTURE.md](ARCHITECTURE.md) for the current data and permission model.

## Email confirmation redirect

Email confirmation remains enabled. The saved Site URL and allowed Redirect URL
are `https://wpxgggpntbeywxjlhpmg.supabase.co/functions/v1/email-confirmed`.
Sign-up and resend explicitly pass `SupabaseConfig.emailRedirectTo`.
Supabase Auth verifies the email before redirecting; the public function only
shows return-to-app instructions and never reads or verifies tokens itself.
Return to the app and sign in after following the email link. Old emails can
retain the previous localhost redirect: request a new email if confirmation is
still needed. Source: `supabase/functions/email-confirmed/index.ts`.

## Decisions

- Use the official stable supabase_flutter 2.18.4 package, pinned in pubspec.
- Use a publishable client key; authorization is enforced by database RLS.
- Authentication owns credentials. public.profiles stores the account
  UUID, full name, phone, role and creation time. Profiles of linked participants
  are readable; only the owner can edit their profile.
- A missing profile is created after authentication. A failed profile fetch
  offers retry/sign-out and never silently assigns a role.
- When email confirmation is required, show clear instructions to open the
  confirmation email and return to login. Offer resend. Password recovery is
  outside this connection milestone; do not enable the existing empty action.
- Work in an isolated copy, verify, then copy only changed source files back
  to the original directory after the filesystem approval.
- Lower the Dart floor from 3.14.0 to the installed 3.13.5; existing dependency
  requirements support it. Do not upgrade the global Flutter installation.

## Account implementation history

1. Create and inspect the selected hosted project; create self-only profiles
   with RLS and explicit minimal grants; verify isolation using rolled-back
   fixture accounts and check project issues.
2. Implement the backend adapter and auth controller. Test session restoration,
   profile failures/retries, stale fetches, role routing and sign-out.
3. Connect login, signup, verification, role selection, profile
   identity and logout. Disable repeated submissions and translate new copy.
4. Run the complete Flutter test suite, targeted analyzer and Android build
   when the local Android toolchain permits. Probe the live API with the
   publishable key. No test emails or real user accounts are created.
5. Review changes, resolve defects, copy the verified changed files to the
   original project and report exactly what was verified.

Apply `schema.sql` before `care_schema.sql` when provisioning or updating a
project. `care_schema.sql` removes legacy direct role-update grants; profile
roles are selected once through `care_set_profile_role`.
Deploy the public email-confirmed function and configure its redirect URL.
Run the rollback SQL and the two-account checklist before demonstrating it.
