# Project audit

Date: 10 December 2026. Version checked: `731a742` on `main`, from a fresh clone.

## How it was checked

| Check | Result |
| --- | --- |
| Fresh clone compared with the previous working folder | All app files identical; nothing was missing from GitHub |
| `flutter analyze` | No issues |
| `flutter test` | 62 of 62 pass |
| Test coverage | 51% of lines (3,008 of 5,925). Database, storage, chat and QR scan code have no tests |
| Release APK | Builds (73 MB, Android 7 or newer, target Android 16) and opens on an emulator up to the welcome screen |
| Database rules | `schema.sql` and migrations 002-004 loaded into an empty local Postgres and tested as owner, provider, admin and visitor |
| Live backend, signed out | Reachable. Every table returned no rows to a visitor |
| Secrets | No known secret key formats found in the Git history. Only the publishable key is in the app |

**Not checked:** signing in to the live app, two-account booking, a physical phone, camera, email delivery, and whether
the live database matches the SQL files in this repository.

## Findings

> **Update, 10 December 2026:** C1-C3, H1-H6 and the business and email parts of M3 are fixed in
> `supabase/migrations/005_booking_and_access_rules.sql` and covered by `supabase/tests/`. The fix also covers two bugs
> found while writing it: cancelled visits kept their time slot, and pets or services with bookings could not be deleted.
> The migration ran on the live database on 12 December 2026, and all 8 of its checks returned OK. The live access rules
> now match the tested ones. The evidence below describes the app before it.

### Critical

| # | Finding | Evidence |
| --- | --- | --- |
| C1 | **Reviews always fail.** Adding a review updates the provider's rating, but the `guard_providers` trigger blocks that update because the person writing is an owner. | A genuine review of a completed visit was refused: "Providers cannot change verification, owner or rating" |
| C2 | **Double booking is possible.** Nothing in the database stops two bookings for the same provider, date and time. | A second owner booked the same slot |
| C3 | **The price comes from the phone.** The database does not compare it with the service. | An 800 service was booked for 1 |

### High

| # | Finding | Evidence |
| --- | --- | --- |
| H1 | Blocked users can still use the database until their session ends; only the app signs them out. | A blocked owner created a booking |
| H2 | Any signed-in user can block or free any provider's time slots. | Both succeeded |
| H3 | Any signed-in user can read every pet, including private notes. | One owner read another owner's pet notes |
| H4 | Bookings are accepted for unapproved providers and for past dates. | Both succeeded |
| H5 | Owners can reopen a completed booking. | Status changed from completed to pending |
| H6 | Once C1 is fixed, an owner could review a provider they never visited. | Succeeded with the C1 blocker switched off |
| H7 | Email confirmation is off in the live project, so people can register with an address they do not own. | Live authentication settings |
| H8 | Terms and Privacy Policy are mentioned at sign-up, but there are no pages to read. | Source code |

### Medium

| # | Finding |
| --- | --- |
| M1 | The app sits in `pet_connect/pet_connect/`. GitHub only runs workflows from the top level, so **automatic checks have never run**. |
| M2 | The Android ID is the placeholder `com.example.pet_connect`, which Google Play rejects. Release builds use the debug signing key. |
| M3 | An owner account can register a business, and a user can change the email address that admins see. |
| M4 | The forgot-email hint and the help request form have no server-side limit on repeated use. |
| M5 | The sample providers in `schema.sql` have invented ratings and review counts. |
| M6 | Uploaded files have no size or type limit in the storage setup. |
| M7 | `schema.sql` deletes all data when run. It needs a safer place and name. |

### Low

| # | Finding |
| --- | --- |
| L1 | 12 bundled images and drawings were not used by name in the code (removed on 12 December 2026). |
| L2 | `design/` held 30 old screen PDFs that no longer matched the app (removed on 12 December 2026). |
| L3 | 9 Dart files are not in the standard format. |
| L4 | Several packages are one or more major versions behind. They work; upgrade them one at a time. |
| L5 | No push notifications. Alerts appear only while the app is open. |

### What already works correctly

These attempts were refused, as they should be: reading another owner's profile or bookings, cancelling someone else's
booking, changing another provider's business or bookings, approving your own business, making yourself an admin,
listing all users, reading help requests, and a provider changing a booking's price.

## Architecture

```mermaid
flowchart LR
  subgraph App[Flutter app]
    S[Screens: lib/features] --> P[Riverpod providers: services/providers.dart]
    P --> V[Auth, Database and Storage services]
  end
  V -->|HTTPS and live updates| B[Supabase]
  B --> A[Auth]
  B --> D[(PostgreSQL with Row Level Security)]
  B --> F[Storage: media, documents]
  S --> M[OpenStreetMap]
```

There is no custom server. The database rules are the only real protection, which is why the findings above matter more
than checks inside the app.

## Database tables

| Table | Stores | Linked to |
| --- | --- | --- |
| `profiles` | Name, contact details, role, status | Supabase login |
| `pets` | An owner's pets | `profiles` |
| `providers` | Businesses, approval, rating, location | `profiles` |
| `services` | Services and prices | `providers` |
| `slots` | Available and booked times | `providers` |
| `bookings` | Visits and their status | `profiles`, `providers`, `pets`, `services` |
| `chats`, `messages` | Conversations | `profiles`, `providers` |
| `reviews` | Stars for completed visits | `bookings`, `profiles`, `providers` |
| `account_help_requests` | Requests for the admin | None |
