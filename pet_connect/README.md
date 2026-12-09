# PetConnect

Trusted pet care, all in one place. A Flutter app with a Supabase backend and three roles:

- **Pet owner**: find verified groomers, vets and sitters, book a service, pay at the salon, chat with the provider, check in with a QR code
- **Service provider**: register a business, manage services, hours and booking requests, scan the owner's QR, see customers and earnings
- **Admin**: verify providers, block users, suspend providers, see reports

University project. Plan (stack, database, build order, timeline, team split):
https://claude.ai/artifact/JrJxQPiiRBq2324dTdgAFZ

| | |
| --- | --- |
| GitHub | https://github.com/petconnectui/pet_connect (private) |
| Supabase project | `pet-connect` in organization `PetConnect` - https://supabase.com/dashboard/project/yoeudvkckagqdjqdgspe |
| Region | Northeast Asia (Tokyo) |

---

## All 30 screens are built

| Part | Screens |
| --- | --- |
| Start | 01 Splash, 02 Welcome, 03 Login (email + Google), 04 Register, 05 Role selection |
| Owner app | 06 Home, 07 Find providers (search + category chips), 08 Provider profile (+ message), 09 Filters, 10 Nearby map, 11 Choose service, 12 Book service (date, time, pet, note), 13 Confirm, 14 Success, 15 My bookings (QR, cancel, reschedule, review), owner profile, my pets |
| Provider app | 16 Registration (3 steps + document upload), 17 Dashboard (earnings, today), 18 Booking requests (accept/decline/complete), 19 Manage services, 20 Schedule (hours + slots), 21 QR check-in, 22 Customers, 23 Messages + chat, 24 Profile |
| Admin console | 25 Admin login, 26 Dashboard, 27 Verify provider (view documents), 28 Users (block), 29 Providers (suspend), 30 Reports (monthly chart) + settings |

The Supabase database is already set up: tables, security rules (RLS), storage buckets and 6 demo providers. The SQL is in `supabase/schema.sql`.

---

## Run it on Windows

### 1. Install once
- Flutter SDK: https://docs.flutter.dev/get-started/install/windows/mobile (add `flutter\bin` to PATH)
- Android Studio (Android SDK + emulator), VS Code with the Flutter extension
- Git: https://git-scm.com/download/win

Then in PowerShell: `flutter doctor` and fix anything red (usually `flutter doctor --android-licenses`).

### 2. Set up the project (one time)
In PowerShell, inside this folder:
```powershell
powershell -ExecutionPolicy Bypass -File .\setup_android.ps1
```
It creates the Android/iOS folders, downloads packages, and adds the camera/location permissions and the login deep link to `AndroidManifest.xml`.

### 3. Run
Start an emulator or plug in your phone (USB debugging on), then:
```powershell
flutter run
```
Nothing else to configure: the Supabase URL and key are already in `lib/config/supabase_config.dart`.

---

## First test

1. **Owner**: Create account > Pet Owner. The home screen shows the 6 demo providers. Add a pet, book "Full grooming" at Happy Paws Grooming.
2. **Provider**: log out, create a second account > Service Provider > Complete registration (upload any photo as ID and license).
3. **Admin**: create a third account (any role). In Supabase > SQL Editor run:
   ```sql
   update public.profiles set role = 'admin' where email = 'your-admin@email.com';
   ```
   Log out, then Welcome > **Admin login**. Approve the new provider.
4. As the provider: add services and hours. As the owner: book it. As the provider: accept, then scan the owner's QR (My bookings > View details) and complete the service. The admin's Reports chart counts it.

**Email confirmation.** Supabase asks new users to confirm their email by default, and its free email sender only sends a few emails per hour. For testing with many accounts, turn it off: Supabase > Authentication > Sign In / Providers > Email > turn off **Confirm email**.

---

## Logins and account types

- **Pet Owner** and **Service Provider** have separate login forms (two tabs on the Login screen).
  After the password (or Google) check, the database function `login_portal`
  confirms the account's role. Using the wrong tab signs the account straight out
  with a message pointing to the right tab. Admins use the separate Admin login.
- A new account gets its role from the tab it signed up / first logged in from (once; it can't be changed later).
- 5 wrong passwords lock that email on the device for 5 minutes.
- Forgot password: reset link opens "Set a new password"; Forgot email: hint by phone number, or ask the admin.

### Database updates
New features are in `supabase/migrations/` (002 images, 003 forgot-email help, 004 login roles).
On a fresh Supabase project run `schema.sql` first, then the migration files in order.

### Checks
- `TEST_LOGIN.bat` - `flutter analyze` + all automated tests (offline). Results: `analyze_report.txt`, `test_report.txt`.
- `LIVE_LOGIN_CHECK.bat` - checks the login rules against the real database (creates 2 test accounts). Result: `e2e_report.txt`.

## Google sign-in (optional)
1. Google Cloud Console > APIs & Services > Credentials > create an **OAuth client ID** (type: Web application). Add the redirect URI `https://yoeudvkckagqdjqdgspe.supabase.co/auth/v1/callback`.
2. Supabase > Authentication > Sign In / Providers > **Google** > paste the Client ID and Secret > enable.
3. The app redirect `io.petconnect.app://login-callback` is already allowed in Supabase (URL Configuration) and added to Android by `setup_android.ps1`.

---

## Push to GitHub
Double-click **`push_to_github.bat`**. The first time, Git opens a browser: sign in as **petconnectui** and authorize. Run it again any time to upload new changes.

Teammates: GitHub repo > Settings > Collaborators > add their usernames. They then run:
```powershell
git clone https://github.com/petconnectui/pet_connect.git
cd pet_connect
powershell -ExecutionPolicy Bypass -File .\setup_android.ps1
```

---

## Folder structure
```
lib/
  main.dart                    starts Supabase and the app
  config/supabase_config.dart  project URL + publishable key + deep link
  app/                         colors, theme, routes, router (role-based redirects)
  core/utils/                  format (Tk, dates, times), validators
  core/widgets/                buttons, inputs, cards, chips, provider card, profile widgets
  models/                      AppUser, Pet, ProviderProfile, PetService, Booking, Chat/ChatMessage
  services/
    auth_service.dart          login, register, Google, role, admin login, block check
    database_service.dart      every table read/write, live streams
    storage_service.dart       photo + document uploads
    providers.dart             Riverpod providers used by the screens
  features/
    auth/                      01-05
    owner/                     06-15, my pets, owner profile, booking state
    provider/                  16-22, 24
    chat/                      23
    admin/                     25-30
supabase/schema.sql            tables, triggers, RLS policies, storage, demo data
design/                        the 30 UI designs (PDF) + overview image
```

## How the data is protected (for the report)
- **Row Level Security** on every table: owners only see their own pets and bookings, providers only their own bookings and chats, owners only see *verified* providers.
- **Database triggers** stop cheating: a user can choose their role once (owner or provider only), providers can't verify themselves or change ratings, providers can only change a booking's status, owners can only cancel or reschedule.
- **Storage**: photos in the public `media` bucket; ID and licence files in the private `documents` bucket, readable only by their owner and admins (through 1-hour signed links).

## Useful commands
```powershell
flutter run                      # run on emulator / phone
flutter analyze                  # find code problems
flutter test                     # unit tests
flutter build apk --release      # APK: build\app\outputs\flutter-apk\app-release.apk
```
