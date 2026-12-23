# Changelog

## 1.2.0

### Booking requests expire (`supabase/migrations/011_booking_expiry.sql`, live since 24 December 2026)
- A request the provider does not answer before its start time becomes "Expired". Supabase Cron checks every minute,
  so this also works while the app is closed
- The owner and the provider are both notified, and each has an Expired tab
- A request can no longer be accepted after its start time

### Playful look
- Rounder cards, buttons and fields, a paw on main buttons, and a colour for each kind of pet
- New fonts: Fredoka for titles and buttons, Nunito for text
- Smooth motion: buttons and cards spring when pressed, pages slide and can be swiped back, lists bounce softly, with a light vibration on taps
- Our own drawings: a dog, cat and rabbit, and small doodles on home, login, dashboard and status screens

### Also new
- Messages for pet owners, opened from the home page, with live conversations
- "Book service" goes straight to date and time; the service is chosen once. Booking now has 2 steps

### Removed
- The pet types banner on the provider dashboard, the "Looking for more care?" banner under My bookings, and the
  sign-up line on the Service Provider login tab. Businesses register from Profile, "Register my business"
- Unused code and an unused photo. The home page cards now have their own file, `home_widgets.dart`

## 1.1.0

### On time, late and missed visits (`supabase/migrations/008_late_and_missed_visits.sql`, live since 23 December 2026)
- Reminders on the phone 1 day, 2 hours and 30 minutes before a confirmed visit, also when the app is closed
- Pet owners can answer "I'm coming" or say they are 5, 10 or 15 minutes late, and the business is told
- After 15 minutes the business can mark a visit as missed, and correct a mistake the same day
- 2 missed visits in 90 days ask for confirmation of new bookings; 3 pause booking for 7 days
- Visit record page; bookings show the length of the service

### Money for businesses (`supabase/migrations/009_expenses_and_account_deletion.sql`, live since 23 December 2026)
- Money tab with today, this month and 6 months: income, expenses, profit, a chart and a report to copy
- Expenses by type, with costs that repeat every month. Only the business can see them
- Messages moved from the bottom bar to the dashboard

### Service descriptions (`supabase/migrations/010_service_descriptions.sql`, live since 23 December 2026)
- Every service has a description of what is included; long ones open with "Read more"
- Businesses write it when they add or edit a service, and are reminded when it is missing

### Also new
- Walking and training as service categories
- Terms of use, privacy policy and Delete my account
- App ID `io.petconnect.app`, release signing, and a start-up screen with the logo

### Home first (`supabase/migrations/007_visitor_home_and_pet_types.sql`, live since 23 December 2026)
- Location is asked for only when someone wants to sort by distance or use the map, never on first open
- The app opens on the home page. Visitors can search, filter, open businesses and see services, prices and free
  times without an account
- An account is asked for only when booking or messaging, and the chosen service and time are kept through sign-up
- Businesses choose the pets they care for and can mark themselves as specialists; owners can browse by pet, and
  specialists are listed first
- Visitors never receive phone numbers, emails, owner names or documents; the database refuses them
- Removed the intro slides and the welcome page, which the home page replaces

Database part live since 12 December 2026 (`supabase/migrations/005_booking_and_access_rules.sql` and
`006_notifications.sql`).

### Added
- Notifications for owners, providers and admins, saved in Supabase, with an unread count on the bell, a
  notifications page, "Mark all read", and a pop-up when one arrives
- Search screen that opens from the home search box and finds approved providers by name
- App icon made from the PetConnect paw logo (Android and web)

### Removed
- The old screen designs (design/), unused photos and drawings, the asset pack's design tokens and notes, and
  unused screenshots
- Scripts that were no longer needed: CHECK_BUGS.bat, TEST_LOGIN.bat, LIVE_LOGIN_CHECK.bat with tool/auth_e2e.dart,
  and setup_android.ps1
- The inactive web publishing workflow and its guide, and the reference copies in supabase/tables/

### Changed
- Removed "Forgot password?" from the admin login and the account help requests from the admin panel
- The forgot-email screen no longer sends requests to the admin
- Removed design screen numbers and other comments that repeated the code

### Fixed
- Reviews, which the database refused every time
- Cancelled and rescheduled visits now free their old time slot
- Pets and services that have bookings can be deleted
- Deleted pets, services and times disappear from the list straight away, and an error is shown if nothing was deleted

### Security
- A provider's time can be booked only once, even in the same second
- The database sets the price, service, provider and owner names on a booking
- Bookings need an approved provider, an active service, the owner's own pet and a time that is still ahead
- Visits move one step at a time, and finished visits cannot be reopened
- Blocked accounts lose access to app data straight away
- Only the provider can change their time slots, and only owners can see their pets
- Reviews are accepted only for the provider that was visited

## 1.0.0

### Added
- Map with your location, nearest providers, distance and directions
- Business location that providers can set and change on a map
- Location section on provider profiles, and directions from booking details
- Daycare filter, provider count and nearest-first order in Explore
- Next visit, pets and service shortcuts on the owner home screen
- Message button on booking cards and provider profiles
- Check-in QR codes, reviews and rescheduling
- Favourites, kept on the device, with their own filter in Explore
- Provider dashboard with waiting requests, today's visits and monthly earnings
- Closed tab for declined and cancelled bookings, and a button to message the owner
- Map location on the admin's provider review page
- Tablet and desktop layouts

### Changed
- New booking requests show "Request sent" until the provider accepts
- Rescheduling offers only times that are still ahead
- Providers without reviews show "No reviews yet"
- Declining a booking, deleting a service and suspending a provider ask for confirmation
- Booking review says when a visit can be changed or cancelled, without a time limit the app does not enforce
- Admin overview and provider screens show errors with a retry instead of zeros

### Fixed
- Notification switch now turns alerts on and off, and is remembered on the device
- Time slots are checked again just before booking or rescheduling
- Providers are alerted when an accepted booking is moved
- Approving a provider from a directly opened link
- Screens that overflowed on small phones or with large text
- Android internet, camera and location permissions, and the login link

### Known limits
- Favourites and the notification choice stay on one device and are not synced to the account
- Notifications show while the app is open; there are no phone push notifications
