# PetConnect UI/UX redesign

## 1. Audit (before)

| Area | Problem found |
|---|---|
| Visual identity | Six competing accent colours (orange, sky, bubblegum, mint, sunny, teal); no single brand colour. |
| Decoration | Gradients on the home banner and covers, paw-print wallpaper, bobbing/popping animations on most screens. |
| Icons | Material icons mixed with emoji and Unicode symbols (stars, bullets, ticks) in titles and messages. |
| Type | Google Fonts downloaded at runtime; weights 700-900 everywhere, so nothing stood out. |
| Shape | Corner radii from 10 to 30 px, pill buttons, circles and squares mixed on one screen. |
| Layout | Phone layout stretched to full width on desktop; no sidebar or rail; forms 560+ px wide. |
| Auth | Login role tabs in solid colour; forgot/reset screens with large coloured circles and mascots. |

## 2. Direction

Calm, trustworthy and practical: a pet-care service people hand their animals to.
One evergreen brand colour, warm neutrals, a single amber accent used only for
ratings and attention, flat surfaces separated by 1 px borders instead of shadows.

## 3. Design system (lib/app/colors.dart, lib/app/theme.dart)

- **Colour**: primary `#0F5F57`, primaryDark `#0A4741`, primaryLight `#E7F0EE`;
  background `#F7F7F5`, surface white, border `#E5E4E0`; text `#16181D` / `#5F646D` / `#8B9098`;
  accent `#B45309` (ratings, badges); success, warning, danger, info with light tints.
- **Type**: Inter, bundled (400/500/600/700). Headings 600 with slight negative tracking; body 14-16.
- **Spacing**: 4-pt scale `Space.xs 4 … xxxl 48`.
- **Radius**: `Radii.sm 8`, `md 10` (inputs, buttons), `lg 14` (cards), `xl 20` (sheets).
- **Elevation**: none on cards; a soft shadow only on floating pop-ups.
- **Icons**: Phosphor (Regular, Fill for selected/active states). No emoji or Unicode symbols.

## 4. Components

PrimaryButton (48 px), AppTextField, StatusChip (dot + label), AppCard (border, hover),
SectionHeader, EmptyState, IconTile, Eyebrow, StepProgress, ProviderCard (compact and full),
booking pop-up card, AppShell navigation, AuthFrame, ResponsiveFrame.

## 5. Responsive behaviour

| Width | Signed-in shell | Auth screens | Other pages |
|---|---|---|---|
| < 720 | Bottom navigation bar | Full-width form | Full width |
| 720-1080 | Navigation rail | Centred form, 520 max | Centred column, 760 max (chat 900) |
| ≥ 1080 | 248 px sidebar, content 980 max | Brand panel + form (480 max) | Same as above |

## 6. Screens

Splash, Welcome, Onboarding (3 steps), Login (owner / provider), Register, Role, Forgot
password, Reset password, Forgot email, Owner home, Find providers, Provider profile,
Booking flow and success, My bookings, My pets, Owner profile, Provider dashboard,
requests, services, schedule, QR check-in, customers, branding, Chat, Admin.
All use the shared theme and components above; business logic, routes, Supabase
calls and role checks are unchanged.

## 7. Custom images (optional)

Drop files into `assets/images/` and they replace the built-in placeholders:
`app_logo.png`, `welcome.png`, `onboarding_1.png` … `onboarding_3.png`, `home_banner.png`.

## 8. QA checklist

- `flutter analyze` clean, `flutter test` green (TEST_LOGIN.bat).
- `flutter build web` succeeds (CHECK_BUGS.bat).
- No emoji: search the code for emoji ranges returns nothing.
- Check 390 px, 800 px and 1440 px widths for each role.
