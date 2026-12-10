# Setup

## Requirements

- Flutter 3.41 or newer, with `flutter doctor` showing no errors
- Android Studio (SDK and emulator) for Android builds
- Git

The `android/` and `web/` folders are included. `setup_android.ps1` recreates the platform folders, adds iOS, and
checks the Android permissions and login link. iOS also needs camera, photo and location descriptions in `Info.plist`.

## Create an admin

1. Sign up in the app with any role.
2. In Supabase > SQL Editor run:
   ```sql
   update public.profiles set role = 'admin' where email = 'admin@example.com';
   ```
3. Log out, then choose **Admin login** on the welcome screen.

## Use your own Supabase project

1. Run `supabase/schema.sql` on a **new, empty** project. It drops existing tables, so never run it on a project
   that has data.
2. Run the files in `supabase/migrations/` in order.
3. Put the project URL and publishable key in `lib/config/supabase_config.dart`.

## Authentication settings

In Supabase > Authentication:

| Setting | Value |
| --- | --- |
| URL Configuration > Site URL | `http://localhost:8080` |
| URL Configuration > Redirect URLs | `http://localhost:8080/**` and `io.petconnect.app://login-callback` |
| Email > OTP expiration | `120` seconds |

New users confirm their email by default, and the free email sender is limited to a few emails per hour.
For testing with many accounts, turn off **Confirm email**.

### Google sign-in (optional)

1. In Google Cloud Console create an OAuth client ID of type *Web application* with the redirect URI
   `https://yoeudvkckagqdjqdgspe.supabase.co/auth/v1/callback`.
2. In Supabase > Authentication > Sign In / Providers > Google, paste the client ID and secret and enable it.

## Account rules

- Owners and providers have separate login tabs. `login_portal` in the database checks the role, so the wrong tab
  signs the account out with a message. Admins use the separate admin login.
- A role is chosen once and cannot be changed later.
- Five wrong passwords lock that email on the device for five minutes.

## Try the full flow

1. As an owner, add a pet and book a service.
2. As a provider, register a business and set its map location.
3. As an admin, approve the provider.
4. As the provider, accept the booking, scan the owner's check-in code and complete the visit.

## Build

```powershell
flutter build apk --release
flutter build web --release
```

## Links

- [Supabase project](https://supabase.com/dashboard/project/yoeudvkckagqdjqdgspe) (region: Tokyo)
- [Project plan](https://claude.ai/artifact/JrJxQPiiRBq2324dTdgAFZ)
