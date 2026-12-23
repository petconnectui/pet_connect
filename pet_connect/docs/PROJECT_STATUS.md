# Project status

Last updated: 23 December 2026.

**Now:** version 1.1.0. Visitors see the home page first (007, live). Late and missed visits (008), expenses with
account deletion (009) and service descriptions (010) are written and tested, but still have to be run on the live database. Next: run 008, 009
and 010 in that order, test on a physical phone, then follow [Publishing](PUBLISHING.md).

## Roadmap

Each step ends with tests and a short report.

| Step | Work | Finished when | Needs approval |
| --- | --- | --- | --- |
| 1 | **Fix the database.** Reviews, double booking, prices, blocked users, slots, pet privacy, booking rules. New migration and rule tests. | Every attack in the audit is refused and genuine reviews work | Running the SQL on the live database |
| 2 | **Repository.** Move the app to the top level, turn on automatic checks, branches and pull requests, issue templates. | Checks run on GitHub for every change | Moving folders; removing old files |
| 3 | **App gaps.** Terms and Privacy pages, Android ID and signing, screen improvements, tests for untested screens. | Signed build installs and upgrades | Android ID; text of the legal pages |
| 4 | **Real testing.** Two accounts and a physical phone, with written results. | Every row in FEATURE_STATUS has a real result | Creating test accounts |
| 5 | **Learning guides.** Codebase, database, backend, GitHub, testing and release guides; learning roadmap. | Every project file is explained | - |
| 6 | **Viva and presentation.** 200 project-specific questions, slides, script, demo plan. | You can practise from them | - |
| 7 | **PDFs, final review and completion report.** | All documents match the final code | Any public deployment |

Guides and viva answers come after the fixes, so they describe the final app.

## How to resume

1. Read [PROJECT_AUDIT.md](PROJECT_AUDIT.md), then this file.
2. Work in the clone of `petconnectui/pet_connect`, never in `_backup`.
3. Continue with the first unfinished step above.

## Rules

- Never run `supabase/schema.sql` on the live project: it deletes all data.
- Test database changes on an empty local database first.
- Do not force-push `main`.
