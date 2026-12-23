# Feature status

Last updated: 24 December 2026, version 1.2.0.

"Built" means the code exists and connects to the backend. It does not mean it was tested on the live system.
**"Tested live"** means it was checked on 12 December 2026 against the live database with temporary test accounts
(deleted afterwards), and on an Android emulator for the screens. No feature has been tested on a physical phone yet.

"Fixed" means the database fix is live (12 December 2026) and covered by automated rule tests. The app has not been
used with it on a phone yet.

| Feature | Users | Status | Automated test | Notes |
| --- | --- | --- | --- | --- |
| Home without an account | Visitors | Built | Yes | Live since 23 December 2026 |
| Browse by pet, specialists | All | Built | Yes | Live since 23 December 2026 |
| Registration and role choice | All | Built | Little | Email confirmation is off |
| Login with separate owner and provider tabs | All | Built | Yes | Role is checked in the database |
| Password reset | All | Built | Partly | Email delivery not tested |
| Google sign-in | Owner, provider | Not active | No | Code exists; switched off in Supabase |
| Forgot email | All | Built | No | Shows a hidden email hint by phone number |
| Profile and photos | Owner, provider | Built | No | Image upload not tested |
| Pets | Owner | Tested live | Yes | Add, edit and delete checked on the live database; delete also through the app |
| Search | Owner | Tested live | Yes | Finds approved providers by name |
| Explore, filters, favourites | Owner | Built | Yes | Favourites stay on one device |
| Map, distance, directions | Owner | Built | Yes | Phone location not tested |
| Booking | Owner | Tested live | Yes | Price set by the database; request reaches the provider |
| Reschedule and cancel | Owner | Fixed | Yes | Frees the old time slot |
| Booking requests | Provider | Tested live | Yes | Accept, check in, complete and decline |
| Services | Provider | Built | Yes | |
| Schedule and time slots | Provider | Fixed | Database rules | Only the provider can change slots |
| QR check-in | Both | Built | No | Camera not tested |
| Reviews | Owner | Fixed | Database rules | Never worked before 12 December; the live database had 0 reviews |
| Chat and Messages list | Owner, provider | Built | Yes | Not tried on two phones yet |
| Booking requests expire | Owner, provider | Built | App and database tests | Database part live since 24 December 2026; Cron expired a real request |
| Notifications | All | Tested live | Yes | Saved in Supabase; unread count, read status and live pop-ups checked |
| Provider approval | Admin | Tested live | Yes | Admin is notified, provider is told the result |
| User blocking | Admin | Fixed | Yes | Enforced by the database |
| Reports | Admin | Built | Little | |
| Online payment | Owner | Not implemented | - | Pay at the salon |
| Push notifications | All | Not implemented | - | |
| Terms and Privacy pages | All | Working | App tests | |
| Visit reminders on the phone | Owner | Working | App tests | Android only |
| Late answers, missed visits, visit record | Owner, provider | Working | App and database tests | Database part live since 23 December 2026 |
| Income and expenses | Provider | Working | App and database tests | Database part live since 23 December 2026 |
| Delete my account | Owner, provider | Working | App and database tests | Database part live since 23 December 2026 |
| Service descriptions | All | Working | App and database tests | Database part live since 23 December 2026 |
| Walking and training categories | All | Working | Database tests | Database part live since 23 December 2026 |
