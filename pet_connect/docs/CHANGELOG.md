# Changelog

## Unreleased

Database part live since 12 December 2026 (`supabase/migrations/005_booking_and_access_rules.sql`).

### Fixed
- Reviews, which the database refused every time
- Cancelled and rescheduled visits now free their old time slot
- Pets and services that have bookings can be deleted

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
- Alerts appear while the app is open; there are no push notifications
