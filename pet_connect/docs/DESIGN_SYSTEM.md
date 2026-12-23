# Design system

Defined in `lib/app/colors.dart` and `lib/app/theme.dart`. Use these names instead of raw values.

## Colour

| Token | Value | Use |
| --- | --- | --- |
| `primary` | `#F47B3B` | Fills: main buttons, selected items |
| `onPrimary` | `#29252A` | Text and icons on orange |
| `primaryText` | `#C2410C` | Orange text, icons and links on light backgrounds |
| `accent` | `#7C3AED` | Highlights and the selected map pin |
| `rating` | `#F59E0B` | Stars only |

White text on `primary` does not have enough contrast. Use `onPrimary`.

## Type

Titles, buttons and the logo name use Fredoka (`AppTheme.titleFont`). All other text uses Nunito (`AppTheme.font`). Both are bundled with the app under the SIL Open Font License (see `assets/fonts`). No fonts are downloaded at runtime.

## Spacing and shape

| Scale | Values |
| --- | --- |
| `Space` | xs 4, sm 8, md 12, lg 16, xl 24, xxl 32, xxxl 48, screen 20 |
| `Radii` | sm 12, md 18, button 26, lg 24, xl 32, pill 999 |

## Components

Shared widgets are in `lib/core/widgets/`. Reuse them before making a new one.

- Motion is in `motion.dart`: `Press` (shrinks and springs back), `PopIn` (content settles in), `Pop` (icons bounce in). It plays once, never loops, and is off when the phone reduces motion.
- Doodles (`doodles.dart`) are small and few: at most four on a screen, never behind text.
- The main button of a page ends with a paw in a white circle (`PrimaryButton`).
- Every list has loading, empty, error and filled states. Errors offer **Try again**.
- Buttons are at least 48 px tall. Icon-only buttons have a tooltip.
- Layouts work from 320 px phones to desktop, and with larger system text.
- Icons are Phosphor: regular by default, filled when selected.
- Show only real data: "No reviews yet", never a 0.0 rating. Category photos are labelled "Stock photo".
