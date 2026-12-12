# Testing

```powershell
flutter analyze
flutter test
```

| File | Covers |
| --- | --- |
| `auth_logic_test.dart` | Login lock, login tabs, password reset link |
| `login_screen_test.dart` | Owner and provider login, wrong-tab handling, lock countdown |
| `notifications_search_test.dart` | Notification badge, reading and marking all read; provider search |
| `owner_home_test.dart` | Home with data, without data and on errors |
| `owner_flow_test.dart` | Profile to booking request, filters, chat, rescheduling, taken slots, favourites |
| `provider_admin_test.dart` | Provider bookings and services, admin approvals, users and error states |
| `location_test.dart` | Map, distance order, directions, setting a business location |
| `widget_test.dart` | Form validation, models and formatting |

Tests use sample data and never contact the live backend.

## Database rules

`supabase/tests/` loads the SQL files into an empty Postgres inside Node and tries to break the rules as an owner,
provider, admin, blocked user and visitor. It needs [Node.js](https://nodejs.org) 20 or newer and never connects to
Supabase. Run it after every change in `supabase/`.

```powershell
cd supabase	ests
npm install
npm test
```

## Live login checks

`LIVE_LOGIN_CHECK.bat` runs `tool/auth_e2e.dart` against the real Supabase project. It checks roles, login tabs,
password rules and Row Level Security. Each run **creates two test accounts**; delete them afterwards in
Supabase > Authentication > Users.

## Manual checks before a release

- Location permission, map and directions on a real phone
- QR check-in with two devices
- Password-reset email link
- Google sign-in, if enabled
