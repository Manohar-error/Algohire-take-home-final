# QA Engineer take-home: Shady Meadows B&B, Restful-booker and booking data

Submission for the Algohire Technologies QA Engineer assessment.

**Walkthrough video (3 min):** _add your Google Drive or Loom link here_

## What is where

| # | Deliverable | Path |
|---|---|---|
| 1 | This index | `README.md` |
| 2 | Report: Parts 1, 2, 4, 5 (summary), 6 and 7 | [`report/report.pdf`](report/report.pdf) (HTML source in `report/site/`) |
| 3 | 41 test cases, 8 marked to automate first | [`test-cases/test-cases.xlsx`](test-cases/test-cases.xlsx) and `.csv` |
| 4 | Postman collection (34 requests) and environment, secrets blank | [`api/collection.json`](api/collection.json), [`api/environment.json`](api/environment.json), [`api/README.md`](api/README.md) |
| 5 | SQL: data, queries with one-line explanations, audit, constraints | [`sql/queries.sql`](sql/queries.sql), [`sql/schema_and_data.sql`](sql/schema_and_data.sql) |
| 6 | Evidence named after test and bug IDs | [`evidence/`](evidence/README.md) |
| 7 | Automation (bonus): 3 Playwright tests + Newman runner | [`automation/`](automation/README.md) |

## Scope

- **Website:** live https://automationintesting.online (restful-booker-platform v2.2), public site and admin area. I used the live site, not a local copy.
- **Website API:** the `/ui-api/*` calls the site makes and the same services under `/api/*`.
- **Restful-booker API:** https://restful-booker.herokuapp.com against its docs at `/apidoc/index.html`.
- **Data:** the dataset from the brief on PostgreSQL 16.
- **Out of scope on purpose:** load, security attacks, and anything that could delete or overwrite shared data. Details in the report.

## Environment

- **Testing environment** (exploratory sessions, screenshots, recording, API, site evidence and SQL): Dell laptop, Windows 11, 5 December 2026, about 11:40 to 12:30 IST. Chromium 131 via Playwright 1.49.1 (desktop 1440x900, mobile 375x812), Newman 6.2.3, curl 8.7.1, PostgreSQL 16.16.
- **Verification rerun:** Dell laptop, Windows 11, Node.js 24.12.0, npm 11.6.2, Playwright 1.49.1 (Chromium), Newman 6.2.3. Output committed 6 December 2026. Results: 3 Playwright tests passed, chained API flow 28/28 assertions. See `evidence/automation_run_windows.txt` and `evidence/api/newman_chained_flow_run_windows.txt`.
- Every evidence file has its own timestamp.
- Made-up data only (`@example.test` emails, `0700000000x` phones). No tokens or passwords in this repo.

## Headline findings

1. Availability search offers rooms already booked for part of the dates; the booking then fails and the page crashes (BUG-01, BUG-02).
2. Guest messages, with email and phone, are readable without logging in (BUG-04).
3. The website's booking API accepts a non-existent room, past dates and a guest-set `depositpaid: true` (BUG-06).
4. Only the first three rooms ever show on the public site (BUG-05).
5. In the data, room 101 is double booked and the second guest was charged twice (BUG-12).

## Run it yourself

```bash
cd automation && npm install && npx playwright install chromium
npm run test:ui                                   # 3 Playwright tests (no credentials needed)
RB_USERNAME=... RB_PASSWORD=... npm run test:api  # chained Restful-booker flow via Newman
```

## AI tools

I used an AI assistant to help draft scripts, the Postman collection, SQL and report wording.
Every finding comes from requests I actually sent and screens I actually saw; the raw request/response, screenshots and query output are in `evidence/`.
I re-ran every query and test myself and checked outputs against the claims. This caught a wrong SQL result (Q4 showed 31 nights for empty rooms) and two automated tests that were failing for the wrong reason.
Numbers in the report were checked against the run files, not typed from memory.
