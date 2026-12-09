# PetConnect - login system report (9 Dec 2026)

## Done and verified
| Item | How it was checked | Result |
|---|---|---|
| Supabase migrations 002, 003, 004 | Checked the live database: none were applied. Applied all three in the SQL Editor, then queried columns, functions, RLS and grants | Applied. All 10 tables have RLS on; 3 guard triggers present |
| `login_portal` role check (database) | SQL test as each of the 3 existing accounts (owner, provider, admin) in both tabs | 6/6 correct: right tab = ok, wrong tab = refused, admin refused in both |
| Security tidy-up | `login_portal` was callable by logged-out users (it refused them anyway); removed that permission | Done (also in 004 file) |
| `flutter pub get`, `flutter analyze` | Ran on your PC (Flutter 3.41.9) | No issues found (fixed 16 warnings) |
| Web build | `flutter build web` on your PC | Built OK |
| App starts | `flutter run -d web-server --web-port 8080` on your PC | Served at http://localhost:8080, onboarding screen showed |
| Unit + widget tests (25) | `flutter test` on your PC | 25/25 passed (see automated_tests_result.txt) |
| Live login checks (19) | `tool/auth_e2e.dart` against real Supabase | 19/19 passed (see live_login_check_result.txt) |
| Bug found and fixed | Test showed phone numbers like `+880 1712-345678` were rejected | Fixed validator, test added |

Widget tests cover: two separate forms, text kept per tab, owner and provider login,
wrong-tab refusal + Switch button, admin refused, wrong tab not counted as wrong password,
5 wrong passwords -> lock + countdown, empty-form validation, Google/Create account use the
selected tab, Forgot email/password links.

Live checks cover: sign-up from each tab sets the role, role can't be changed afterwards,
owner/provider refused in the wrong tab, wrong password rejected, login_portal refuses
logged-out callers and unknown tabs, forgot-email hint (+880 format, masked), help requests
can be sent but not read by owners/strangers (RLS), forgot-password email accepted.

## Not tested (and why)
- Clicking through the running app in a real browser: the Claude in Chrome connection stopped
  responding during testing. The same screens were tested with Flutter widget tests instead.
- Google login: Google is switched off in Supabase (Authentication -> Sign In / Providers).
  It needs a Google Cloud OAuth client ID/secret, which only you can create.
- Opening a password-reset email link: Claude can't read your Gmail. The request itself was accepted by Supabase.
- Dashboards after login with real accounts: your real passwords weren't used.

## Needs your action
1. Supabase -> Authentication -> URL Configuration: Site URL `http://localhost:8080`,
   Redirect URL `http://localhost:8080/**` (needed for reset links and Google).
2. Supabase -> Authentication -> Email: set Email OTP Expiration to 120 (2-minute reset links).
3. Google sign-in: create the OAuth client in Google Cloud and paste it into Supabase.
4. Delete the 2 test accounts `petconnect82+e2e.owner...` / `petconnect82+e2e.provider...@gmail.com`
   (Authentication -> Users) and the "E2E test" row in table `account_help_requests`, if you want.
5. Push to GitHub with push_to_github.bat.
