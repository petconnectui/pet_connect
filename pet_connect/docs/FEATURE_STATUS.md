# Feature status

Date: 10 December 2026. Evidence for each problem is in [PROJECT_AUDIT.md](PROJECT_AUDIT.md).

"Built" means the code exists and connects to the backend. It does not mean it was tested on the live system.
**No feature has been tested end to end on a physical phone yet.**

"Fixed" means the database fix is live (12 December 2026) and covered by automated rule tests. The app has not been
used with it on a phone yet.

| Feature | Users | Status | Automated test | Notes |
| --- | --- | --- | --- | --- |
| Onboarding and welcome | All | Built | Little | Opened on an emulator |
| Registration and role choice | All | Built | Little | Email confirmation is off |
| Login with separate owner and provider tabs | All | Built | Yes | Role is checked in the database |
| Password reset | All | Built | Partly | Email delivery not tested |
| Google sign-in | Owner, provider | Not active | No | Code exists; switched off in Supabase |
| Forgot email and help request | All | Built | No | |
| Profile and photos | Owner, provider | Built | No | Image upload not tested |
| Pets | Owner | Fixed | Database rules | Makes pets private |
| Explore, filters, favourites | Owner | Built | Yes | Favourites stay on one device |
| Map, distance, directions | Owner | Built | Yes | Phone location not tested |
| Booking | Owner | Fixed | Yes | Stops double booking and changed prices |
| Reschedule and cancel | Owner | Fixed | Yes | Frees the old time slot |
| Booking requests | Provider | Built | Yes | |
| Services | Provider | Built | Yes | |
| Schedule and time slots | Provider | Fixed | Database rules | Only the provider can change slots |
| QR check-in | Both | Built | No | Camera not tested |
| Reviews | Owner | Fixed | Database rules | Never worked before 12 December; the live database had 0 reviews |
| Chat | Owner, provider | Built | Little | |
| Alerts | Owner, provider | Partial | Yes | Only while the app is open |
| Provider approval | Admin | Built | Yes | |
| User blocking | Admin | Fixed | Yes | Enforced by the database |
| Reports | Admin | Built | Little | |
| Online payment | Owner | Not implemented | - | Pay at the salon |
| Push notifications | All | Not implemented | - | |
| Terms and Privacy pages | All | Not implemented | - | Mentioned at sign-up |
