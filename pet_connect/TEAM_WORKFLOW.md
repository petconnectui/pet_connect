# PetConnect team workflow (5 members)

Two things are shared, in two different places:

| What | Where it lives | How it's shared |
| --- | --- | --- |
| **App data**: accounts, pets, bookings, messages, uploaded photos and documents | Supabase (cloud) | Automatically. Every phone/browser running the app sees the same data instantly. |
| **App code**: the screens and logic in `lib/` | GitHub `petconnectui/pet_connect` | Manually: **get** before you work, **push** after you work. |

Nobody's computer needs to stay on. Users only need the app and internet.

---

## One-time setup

**Saief (owner, once):**
1. Double-click `push_to_github.bat` in the project folder. Sign in to GitHub as **petconnectui** when the browser opens.
2. GitHub repo → **Settings → Collaborators → Add people** → add each teammate's GitHub username.

**Each teammate (once):**
1. Install **Git** (https://git-scm.com/download/win), **Flutter**, and **VS Code** with the Flutter extension.
2. Accept the GitHub invitation (email or github.com/notifications).
3. Open PowerShell where you want the project and run:
   ```powershell
   git clone https://github.com/petconnectui/pet_connect.git
   cd pet_connect\pet_connect
   ```
4. Double-click `RUN_PETCONNECT.bat` to run the app (Chrome). Nothing to configure: the Supabase connection is already in the code.

---

## Every day

1. **Before working:** double-click `get_latest_from_github.bat`. You get everyone's latest code.
2. Work on **your own screens** (see the table below) so you don't edit the same files as others.
3. **After working:** double-click `push_to_github.bat`, type one line about what you changed, press Enter.
4. Tell the team group: "pushed: <what you changed>".

## Who owns which files

| Member | Folder / files |
| --- | --- |
| A, Saief (lead) | `lib/features/auth/`, `lib/app/`, `lib/services/`, `supabase/` |
| B, owner app | `lib/features/owner/` |
| C, provider app | `lib/features/provider/` |
| D, admin + chat | `lib/features/admin/`, `lib/features/chat/` |
| E, testing + docs | `test/`, `README.md`, report and slides |

Shared files (`lib/core/`, `lib/models/`, `pubspec.yaml`): tell the group **before** changing them.

## Rules

- **Get before you work, push when you finish.** Small, frequent pushes cause fewer conflicts.
- Never put passwords or the Supabase **secret** key in the code. The publishable key in `lib/config/supabase_config.dart` is safe.
- **Database changes** (new tables or columns): only Saief runs SQL in Supabase. Put the SQL in `supabase/` as a new file (e.g. `supabase/002_add_reviews_text.sql`) and push it, so the change is recorded.
- If `get_latest_from_github.bat` says two people changed the same lines, don't delete anything: ask in the group which version to keep.

## Testing with real phones

- Build an installable app: `flutter build apk --release`
- Share `build\app\outputs\flutter-apk\app-release.apk` (WhatsApp/Drive). Each person installs it, makes their own account, and all of them use the same live data.
