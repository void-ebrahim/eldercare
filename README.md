# Elder Care

تطبيق Flutter بالعربية والإنجليزية لكبير السن ومقدم الرعاية، مرتبط بحسابات Supabase وقاعدة بيانات بصلاحيات لكل مستخدم. الحساب الجديد يبدأ فارغًا، دون حالات أو أدوية أو قياسات تجريبية.

## Run

Use Flutter with Dart 3.13.5 or newer:

```powershell
flutter pub get
flutter run
```

The dedicated Elder Care project URL and public publishable key are configured
in `lib/core/auth/supabase_config.dart`. These are client configuration, not
server secrets. They can be overridden with `--dart-define=SUPABASE_URL=...`
and `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`.

## Account flow

1. Create an account with a real email address and a password of at least eight
   characters.
2. Open the Supabase confirmation email, follow its link and return to sign in.
   The confirmation screen can request another email. Email confirmation stays
   enabled in Supabase. The default hosted email delivery service may have
   sending limits; configure custom SMTP before a wider rollout.
3. Choose Elder or Caregiver. The saved name, phone and role are read from `profiles`.
4. Reopening the app restores the session. Signing out clears local account
   state and closes protected screens. Profile load failures offer retry.

`supabase/schema.sql` creates account profiles and the one-time role assignment
RPC first; `supabase/care_schema.sql` adds the current care tables, policies and
functions and removes legacy direct role-update grants. Apply both scripts in
that order when provisioning or updating a project. Passwords remain in
Supabase Auth. No service role/secret key belongs in the app.

## Real care data

- Elder accounts create, edit and archive medications with times, weekdays and
  date limits; record doses; maintain manual readings, medical cards and contacts.
- An elder issues a single-use link code valid for 15 minutes. A caregiver
  previews the name and confirms the relationship. Either participant can revoke
  access. Unlinked accounts cannot read care records.
- Caregivers select an actually linked elder and see summaries calculated from
  stored records. They can manage safe zones and resolve alerts.
- GPS is captured only on request, with time and accuracy. Saving a location
  outside every enabled safe zone creates an in-app alert. SOS saves a request
  after a cancellable countdown. Phone, maps and sharing use the device.
- Data refreshes every 15 seconds in the foreground, on resume, and manually.
- Medication calendar days use the IANA `Africa/Cairo` time zone in both the app
  and database, including summer time. Reading and location timestamps display
  in the device's local time.

## Current limits

Readings are manual. There is no connected watch, fall-detection model,
background tracking, push notification, SMS or automatic emergency call.
SOS is an in-app record that caregivers see when data refreshes. Dose status is
recorded by the user, never invented from elapsed time. Password recovery is
not included. An APK debug build is for development and demonstration.
All accounts currently use the Cairo medication calendar; a separate time-zone
setting per user is not included.

## Documentation

- [Architecture, data and permissions](docs/ARCHITECTURE.md)
- [Arabic demo and verification checklist](docs/CHECKLIST.md)
- [Care data contract](docs/care-contract.md)
- [Supabase and email setup](docs/supabase-connection.md)

`supabase/care_security_test.sql` verifies permissions and constraints in a
rolled-back transaction. No fixture accounts or medical records remain.
The informational email return page source is in
`supabase/functions/email-confirmed/index.ts`; it does not read authentication
tokens. Its URL must be set as Site URL and allowed Redirect URL in Auth.

## Verification

```powershell
flutter test
flutter analyze
flutter build apk --debug
```

See the checklist for recorded results and physical-device checks. Automated
tests do not send emails. Build output, local SDK paths and signing secrets are
excluded from Git.
