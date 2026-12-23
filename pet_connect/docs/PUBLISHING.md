# Publishing on Google Play

## Files you need

| File | Use |
| --- | --- |
| `app-release.aab` (`flutter build appbundle --release`) | The file Google Play accepts |
| `app-release.apk` (`flutter build apk --release`) | For installing directly on a phone |
| `petconnect-upload.jks` and `key.properties` | The signing key. Private, never in Git. Every update needs the same key |
| App icon 512 x 512, feature graphic 1024 x 500, 2 to 8 phone screenshots | Store page |
| `web/privacy.html` and `web/delete-account.html` | Google Play asks for a public web address for both |

App ID: `io.petconnect.app`. It can never change after the first upload.

## Steps

1. **Account.** Create a developer account at [play.google.com/console](https://play.google.com/console). There is a
   one-time fee, and Google checks your identity.
2. **Web pages.** Put `privacy.html` and `delete-account.html` online and note their addresses.
3. **Create app.** Name PetConnect, language English, type App, Free.
4. **App content.** Privacy policy address, ads: no, app access: give Google a test login for a pet owner and a
   provider, content rating questionnaire, target age 18 and over, data safety (table below).
5. **Store listing.** Short and full description, icon, feature graphic, screenshots, category *Lifestyle*, contact email.
6. **Internal testing.** Upload the `.aab`, add your team's Gmail addresses, install from the link and try everything.
7. **Closed testing.** A personal account created after 13 November 2023 needs at least 12 testers who stay opted in for
   14 days in a row before it can publish. See
   [Google's rule](https://support.google.com/googleplay/android-developer/answer/14151465).
8. **Production.** Apply for production access, then release. Google reviews the app first.

## Data safety answers

| Data | Collected | Shared | Why |
| --- | --- | --- | --- |
| Name, email, phone, photo | Yes | No | Account, bookings |
| Precise location | No: used on the phone only and not sent to us | No | Distance to businesses |
| Messages, photos and files | Yes | No | Chat, pets, business documents |
| App activity (bookings, reviews) | Yes | No | The service itself |

Data is encrypted in transit. Users can delete their account in the app.

## Descriptions

**Short:** Find and book trusted groomers, vets and sitters for every pet, close to home.

**Full:** PetConnect helps you find care for your dog, cat, bird, rabbit, fish or farm animal. Look around without an
account: see services, prices, ratings and free times. Book in three steps, get reminders before your visit, tell the
business if you are running late, chat, and check in with a QR code. Every business is checked by our team first.
Businesses manage their bookings, services, hours, customers, income and expenses in one place.

## Every new version

Raise `version` in `pubspec.yaml` (for example `1.1.1+3`; the number after `+` must always go up), run the tests, build
the `.aab` and upload it.
