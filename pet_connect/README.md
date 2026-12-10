# PetConnect

Trusted pet care, all in one place. University project built with Flutter and Supabase.

| Role | What they can do |
| --- | --- |
| **Pet owner** | Find verified providers on a list or map, get directions, book and reschedule visits, chat, check in with a QR code, leave reviews |
| **Service provider** | Register a business, set its map location, manage services, hours and requests, scan check-in codes, see customers and earnings, message owners |
| **Admin** | Verify providers, block users, suspend businesses, answer account help requests, see reports |

![Finding and booking care](docs/screenshots/find_and_book.png)

![Provider dashboard, bookings, schedule and business page](docs/screenshots/provider.png)

![Admin overview, providers, review and reports](docs/screenshots/admin.png)

## Quick start

Requires [Flutter](https://docs.flutter.dev/get-started/install) 3.41 or newer.

```powershell
git clone https://github.com/petconnectui/pet_connect.git
cd pet_connect\pet_connect
flutter pub get
flutter run
```

The app connects to the shared Supabase project, so there is nothing else to configure.
To set up your own backend, Google sign-in or an admin account, see [docs/SETUP.md](docs/SETUP.md).

## Technology

| Area | Choice |
| --- | --- |
| App | Flutter, Dart, Material 3 |
| State and navigation | Riverpod, go_router (role-based redirects) |
| Backend | Supabase: Postgres, Auth, Realtime, Storage |
| Maps | OpenStreetMap with flutter_map; directions open in Google Maps |

## Project structure

```
lib/
  main.dart            starts Supabase and the app
  app/                 colours, theme, routes, router
  config/              Supabase URL and publishable key
  core/                shared widgets, formatting, validation
  models/              data classes
  services/            auth, database, storage, Riverpod providers
  features/
    auth/              onboarding, login, sign-up, password reset
    owner/             home, explore, map, booking, pets, profile
    provider/          registration, dashboard, services, schedule, check-in
    chat/              conversations and messages
    admin/             verification, users, providers, reports
supabase/              schema, migrations and table definitions
test/                  unit and widget tests
design/                original screen designs
docs/                  guides and screenshots
```

## Security

- **Row Level Security** on every table. Owners see only their own pets and bookings; providers see only their own
  bookings and chats; owners see only verified providers.
- **Database triggers** protect the rules: a role is chosen once, providers cannot verify themselves or change
  ratings, and each side can change only its own part of a booking.
- **Private documents.** ID and licence files are readable only by their owner and admins, through one-hour links.
- The app contains only the Supabase publishable key. Never add the secret key to the code.

## Testing

```powershell
flutter analyze
flutter test
```

See [docs/TESTING.md](docs/TESTING.md) for what is covered.

## Documentation

| Guide | Contents |
| --- | --- |
| [Setup](docs/SETUP.md) | Backend, admin account, Google sign-in, builds |
| [Design system](docs/DESIGN_SYSTEM.md) | Colour, type, spacing and component rules |
| [Testing](docs/TESTING.md) | Automated tests and live checks |
| [Deployment](docs/DEPLOY.md) | Publishing the web app |
| [Team workflow](TEAM_WORKFLOW.md) | Who owns what, and how to share changes |
| [Changelog](docs/CHANGELOG.md) | What changed in each version |
