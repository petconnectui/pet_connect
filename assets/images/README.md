# Your images go here

Drop your pictures in this folder with **exactly** these names. Until a file is
added, the app shows a built-in drawing instead, so nothing breaks.

| File name         | Where it shows                         | Best size            |
|-------------------|----------------------------------------|----------------------|
| `app_logo.png`    | Splash, Welcome, Login (the app logo)  | Square, 512 x 512    |
| `welcome.png`     | Big picture on the Welcome screen      | Tall, 900 x 1100     |
| `home_banner.png` | Right side of the orange Home banner   | Transparent PNG, 600 x 600 (a pet cut-out looks best) |
| `onboarding_1.png` ... `onboarding_4.png` | The 4 intro slides (welcome, find care, book, chat) | Square, 800 x 800 |
| `empty.png`       | "Nothing here yet" screens             | Transparent PNG, 400 x 400 |

After adding or changing a file here, stop the app and run it again
(hot reload does not pick up new images).

## Provider and owner pictures

These are NOT put here. They are uploaded inside the app and saved in Supabase:

- Provider: Profile tab -> **Customize look** -> logo, cover, gallery.
- Admin (for the 6 demo providers): Providers tab -> **Images** on any provider.
- Pet owner: Profile tab -> camera buttons on the photo and cover.
