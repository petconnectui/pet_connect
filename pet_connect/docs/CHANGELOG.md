# Changelog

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
- Two owners who book the same slot in the same second can still both succeed; preventing that needs a database rule
- Alerts appear while the app is open; there are no push notifications
