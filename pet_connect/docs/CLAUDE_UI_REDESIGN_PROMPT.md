# PET CONNECTOR — EXISTING FLUTTER PROJECT UI REDESIGN

You are working inside the supplied existing Pet Connector Flutter project folder.
This is NOT a greenfield rebuild. Do not replace the project or initialize a new app.

## First inspect the project
- Read README.md, docs/REDESIGN_PLAN.md, docs/TEST_REPORT.md and TEAM_WORKFLOW.md.
- Inspect pubspec.yaml, lib/app, lib/features, lib/core, lib/services, lib/models and supabase/schema.sql.
- The current frontend is Flutter/Dart, uses Riverpod, go_router, Phosphor icons and Supabase.
- The current app already has owner, provider and admin routes and real feature screens.
- Existing font assets include Inter. Reuse the current font unless you intentionally add a properly licensed font asset and register it correctly.
- Identify current screens and actual route names before editing.

## Non-negotiable scope
Redesign the existing app in this folder. Preserve its working Supabase backend, authentication, routing, state management, booking logic, provider data, role permissions, messaging and admin functions.
Do not create a second app, second Supabase project, replacement database or duplicate backend.
Do not rewrite working business logic just to change appearance.
Do not run supabase/schema.sql blindly: inspect it first. It contains DROP TABLE statements and can destroy data. Never execute destructive SQL or reset production data as part of a UI redesign.
Do not expose service-role credentials or commit secrets.

## Reference-image rule
Reference screenshots are for visual analysis only. Never use a full screenshot, collage, flattened page, or screenshot crop as an app screen or page background.
Recreate every screen using actual Flutter widgets: Scaffold, SafeArea, CustomScrollView/ListView, Row, Column, GridView, Stack, Card/Container, Text, Image, InkWell, buttons, form fields, dialogs, bottom sheets, navigation components and reusable custom widgets.
Real pet and people photography is allowed as individual image assets inside native layouts. SVG illustrations may be used for onboarding, empty states and status feedback; if rendering SVG in Flutter, check whether flutter_svg is installed and add it deliberately if needed. Never use a whole UI reference screenshot as an asset.

## Asset library
A starter asset library is included under assets/pet_connector/:
- photos/pets/ — individual dog, cat and other-pet photos
- photos/people/ — groomer, veterinarian, owner and walker photos
- photos/services/ — service photography
- illustrations/ — original SVG onboarding, empty-state and status illustrations
- branding/ — Pet Connector paw mark
- design_system/tokens.json and tokens.css — palette and layout tokens
- README.md — asset usage notes
Use assets deliberately, with correct aspect ratios, clipping, semantic labels and image fallbacks. Do not repeat one photo across unrelated services. Do not use a collage as a single image. The library is a starter set; add or request additional individual assets when a screen needs a specific image not present.

## Visual identity
Brand: Pet Connector
- Primary orange: #F47B3B
- Light orange: #FFF0E7
- Lavender: #DCD5F3
- Purple: #8B5CF6
- Warm cream: #FFF6F0
- Soft blush: #F6E4DC
- White: #FFFFFF
- Deep charcoal: #29252A
- Secondary text: #77717D
Design character: premium, friendly, warm, modern, photo-led, uncluttered.
Use generous whitespace, clear hierarchy, soft shadows only where useful, rounded cards, pill filters, consistent icon stroke/weight and accessible contrast.
Use the existing Inter font assets unless a deliberate licensed font addition is made. Avoid arbitrary font downloads at runtime.

## Screen inventory and scope
Inspect routes and current code to map the actual screens. The supplied design folder includes 30 reference PDFs:
01 Splash, 02 Welcome, 03 Login, 04 Register, 05 Role Selection,
06 Owner Home, 07 Find Providers, 08 Provider Profile, 09 Filters,
10 Nearby Map, 11 Select Service, 12 Book Service, 13 Confirm Booking,
14 Booking Success, 15 My Bookings, 16 Provider Registration,
17 Provider Dashboard, 18 Booking Requests, 19 Manage Services,
20 Schedule, 21 QR Scan, 22 Customers, 23 Messages,
24 Provider Profile (own), 25 Admin Login, 26 Admin Dashboard,
27 Provider Verification, 28 User Management, 29 Provider Management,
30 Reports and Settings.
The code may contain additional screens such as My Pets, profile, forgot-password and chat. Do not omit existing functional routes just because they are not in the 30-PDF reference set.

## Implementation approach
1. Create a backup/branch before edits.
2. Audit and map every existing route to its screen and data provider.
3. Establish shared Flutter theme tokens and reusable components before individual screen redesign.
4. Redesign owner screens, then provider screens, then admin screens.
5. Keep the existing Riverpod providers, Supabase calls, models, validators and route names wherever possible.
6. Use actual loading, empty, error and populated states. Do not replace live data with hardcoded demo content.
7. Ensure all controls have real actions and all navigation works.
8. Keep admin as responsive web/tablet layout where appropriate; keep owner/provider mobile-first.
9. Run dart format, flutter analyze and available tests. Fix regressions.
10. Capture and inspect rendered screenshots for visual QA, but screenshots must never be shipped as UI assets.

## First task: Owner Home screen
Start with lib/features/owner/owner_home_screen.dart and the existing components/providers it uses.
- Review the existing screen and preserve its real data and interactions.
- Build a polished home page with header/greeting, location context if available, notifications, search, a photo-led pet-care promotional banner, service category tiles, nearby provider cards, and appropriate booking/pet shortcuts.
- Use the actual signed-in user's name; never hardcode a person's name.
- Use real provider data from existing providers and preserve filters/navigation.
- Use the new individual photo assets in the banner and service/provider presentation where appropriate.
- Provide loading, empty and error states.
- Do not fabricate ratings, distance, availability, price or provider details.
- Make the screen responsive and test on narrow mobile widths.

## Deliverables
- Update the existing Flutter source files in place.
- Keep a concise changelog of files changed and why.
- Report any missing backend data or schema limitation instead of inventing fields.
- Report commands run and their results.
- Do not claim the app is tested unless tests/analyze were actually run.
- Do not stop at a mockup: implement functional Flutter widgets wired to the existing app.
