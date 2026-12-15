# BudgetControle — how we work on this app

Flutter app (Android first), everything stored **only on the phone** (SQLite + shared_preferences).
Owner: ex C# / SQL Server developer. Explanations stay plain and compared to C# / SQL Server.

## The rule: mockup first
Any new screen or visible change → an HTML mockup in `docs/mockups/app-vN.html`, shown at 1366 x 768
with no page scroll, **approved by the owner before any Dart code**.

## Approved mockups

| Mockup | Date | What the owner decided |
|---|---|---|
| `docs/mockups/app-v1.html` | 2026-12-13 | First design, 8 built-in categories, data on the phone only |
| `docs/mockups/app-v2.html` | 2026-12-13 | The 4 main screens |
| `docs/mockups/app-v3.html` | 2026-12-15 | Month total with the % of the budget, % per category, compact New expense, categories: remove / re-order / rename |
| `docs/mockups/app-v4.html` | 2026-12-16 | Two headers proposed (1A = today's look + the labels, 1B = dark card) |
| `docs/mockups/app-v5.html` | 2026-12-16 | **APPROVED — 1A.** The budget is written in the header with *Already spent* / *Remaining*; the scan becomes the card *Add a purchase*; the home keeps only the **last 4 purchases**; new **Report** screen = one month at a time, every purchase of that month |

## Decisions that still hold
- Amounts are kept in **cents** (integers), never doubles.
- A "budget month" can start on any day 1–28 (salary day) — months are grouped in Dart, not in SQL.
- The % per category is the **% of the budget** (owner, 2026-12-15).
- Only one budget is kept (today's). A budget per month in history: not done, the owner must ask for it.
- 3 languages: English, Spanish, French (`lib/l10n/strings.dart`, one key per text).
- Nothing leaves the phone: no cloud, no account, no analytics.

## Checks before saying a job is done
```
cd app
flutter analyze     # must say: No issues found
flutter test        # widget tests + the Report tests with a real SQLite on the PC
```
A real run needs a phone or an emulator connected (`flutter devices`): sqflite does not run on Windows desktop.
