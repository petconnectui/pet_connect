# Project status

Last updated: 23 December 2026.

**Now:** version 1.1.0 is finished. The database updates 007 to 010 are live. All 88 app tests and 52 database rule
tests pass. What each feature does and how it was checked is in [Feature status](FEATURE_STATUS.md).

## Next steps

| Step | Finished when |
| --- | --- |
| Try the signed-in screens with one pet owner and one provider on two real phones | Every row in Feature status has a real result |
| Put `web/privacy.html` and `web/delete-account.html` online | Both have a public address |
| Remove the six sample businesses | Only real businesses are listed |
| Upload to Google Play | Follow [Publishing](PUBLISHING.md) |

## Rules

- Never run `supabase/schema.sql` on the live project: it deletes all data.
- Test database changes on an empty local database first.
- Do not force-push `main`.
