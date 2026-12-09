# Redesign changelog

## Map and location (2026-12-10)

Uses the existing `lat` and `lng` columns. No database change.

- Map: shows you (blue dot), category pins, the selected name, address and distance. It opens on the nearest provider
  and has a "Go to my location" button.
- "Directions" opens Google Maps from the map, the provider profile and booking details.
- Provider profile: new Location section with a small map. "Open map" starts on that provider.
- Explore: nearest providers first when location is on, and a button to turn it on when it is not.
- If location is off, refused or blocked, the app says which and offers the fix.
- Providers can place their pin when registering, and add or change it later from their profile.
- Android: the manifest was missing the internet, camera and location permissions and the login link.
- `location_widgets.dart` (new) and `test/location_test.dart` (new, 7 tests).

## Phase 3: owner screens (2026-12-10)

Not changed: `supabase/`, `lib/services/`, `lib/models/`, `lib/app/router.dart`.

- `choice_widgets.dart` (new): shared date, time and option tiles, date block, rating line, column layout.
- `open_provider_chat.dart` (new): one way to open a chat, used by the profile, booking cards and booking details.
- `common.dart`: the price bar shrinks long prices instead of cutting them off; `FitLabel` for narrow buttons.
- `profile_widgets.dart`: grouped settings rows.
- Explore: result count, two columns on wide screens, "Try again" on errors, search box follows the filter.
- Filters: added Daycare. The distance slider is off until location is known. "Available today" is now
  "Taking bookings", because that is what the data says.
- Map: filled pins, clearer header and provider card.
- Provider profile: Message and Call buttons, details card. "No reviews yet" replaces a 0.0 rating.
- Booking steps: now 1, 2, 3 of 3. Days with no times left say so. The last button says "Send booking request".
- After booking: says "Request sent" while pending, and "Booking confirmed" only once accepted.
- My bookings: date blocks, and a Message button on each card. "Live chat" opened Explore, so it is now "Explore".
- Reschedule: hides times that have already passed today.
- Check-in QR: square corner markers.
- My pets, pet form, profile: new layout.
- `test/owner_flow_test.dart` (new): 6 tests, including the full path from profile to booking request.

Still not saved (needs a decision): favourites and the notification switch.

## Phases 0 to 2 (2026-12-10)

Not changed: `supabase/`, `lib/services/`, `lib/models/`, `lib/app/router.dart`.
A full copy from before the redesign is in `../_backup/`.

### Phase 0: assets
- `pubspec.yaml`: added `flutter_svg`; listed each `assets/pet_connector` sub-folder (before, only its README was bundled).
- `pubspec.lock`: added, so everyone installs the same package versions.

### Phase 1: design system
- `lib/app/colors.dart`, `theme.dart`: orange, lavender and cream palette, new radii, spacing and type.
  Text on orange uses `onPrimary` (charcoal). Orange text uses `primaryText` (darker orange). Both are for contrast.
- `lib/core/widgets/`: buttons, cards, chips, avatars, logo, navigation, empty and error states.
- `lib/core/widgets/app_photos.dart` (new): bundled photos by service type.
- `playful.dart`: a provider with no cover photo gets a photo of their service type, labelled "Stock photo".
- `responsive.dart`: new desktop login panel; fixed its text style.
- `lib/features/**`: colour updates. Also fixed: switch thumbs that were invisible when on,
  and review stars and the favourite heart that did not fill when selected.
- `web/index.html`: browser theme colour.

### Phase 2: Owner Home
- `lib/features/owner/owner_home_screen.dart`: rebuilt layout, same data and navigation.
  New: next visit card, pets row, photo service tiles, loading shapes, "Try again" on errors.
  The list is titled "Nearby providers" only when location is known; otherwise "Verified providers".
- `provider_card.dart`: the compact card shows the starting price; the whole card opens the profile.
- `test/owner_home_test.dart` (new): 4 tests for Home.

### Missing data
- No place name is stored for the owner, so Home cannot show one.
