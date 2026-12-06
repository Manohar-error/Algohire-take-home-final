# Evidence

All captures: 5 December 2026 (IST), Dell laptop, Windows 11; each `.txt` file starts with its own timestamp and response time. The Windows verification rerun was committed 6 December 2026. Names match the test case (TC-) and bug (BUG-) IDs in the report and spreadsheet.

## By bug

| Bug | Files |
|---|---|
| BUG-01 search offers booked room | `recordings/BUG-01_availability_offers_booked_room_then_page_crash.mp4`, `screenshots/BUG-01_step1..3`, `network/BUG-01_network_log.json`, `api/SITE-01`, `api/SITE-02`, `api/SITE-03a..d` |
| BUG-02 page crash on failed booking | `screenshots/BUG-01_step3_result_after_reserve.png`, last entry of `network/BUG-01_network_log.json` |
| BUG-03 back-to-back refused | `api/SITE-06`, `api/SITE-07` |
| BUG-04 messages readable without login | `api/SITE-SEC-01_messages_no_auth.txt`, `automation_run.txt` (TC-NF-03) |
| BUG-05 only 3 rooms shown | `screenshots/S3-01_home_desktop.png`, `screenshots/BUG-01_step1_search_shows_single_room.png`, `network/S3_public_booking_network_log.json` (5 rooms returned) |
| BUG-06 website API accepts what UI does not | `api/SITE-10` to `api/SITE-13`, `network/S3_public_booking_network_log.json` (captured original) |
| BUG-07 raw booking errors | `screenshots/S3-04_empty_submit_errors.png`, `network/S3_public_booking_network_log.json` |
| BUG-08 Restful-booker accepts bad data | `api/API-07` to `api/API-10`, `api/newman_negative_auth_run.json` |
| BUG-09 500 on missing fields | `api/API-06`, `api/API-12` |
| BUG-10 checkin filter | `api/API-13a..e`, `api/newman_negative_auth_run.json` (E07a to E07c) |
| BUG-11 status codes and headers vs docs | `api/AUTH-01`, `api/API-14`, `api/API-16`, `api/newman_negative_auth_run.json` (E03, E04, A01) |
| BUG-12 double booking in data | `sql/all_query_outputs.txt` (D01, D06) |
| BUG-13 accessibility | `network/S1_guest_tour_results.json` (axeHome, axeReservation, tabOrder), `screenshots/TC-NF-01_keyboard_focus_visible_check.png` |
| BUG-14 reservation calendar, capacity, image | `screenshots/BUG-01_step2_reservation_page.png` |
| BUG-15 error bodies leak internals | `api/SITE-14`, `api/SITE-16`, `api/API-01` (headers) |
| BUG-16 logout on login page, 500 | `screenshots/BUG-16_logout_button_on_login_page.png`, `network/S2_admin_logged_out_results.json` |
| BUG-17 reversed search dates | `screenshots/TC-NE-07_reversed_search_dates.png` |

## By folder

- `api/` request and response captures. `API-*` and `AUTH-*` are Restful-booker, `SITE-*` are the website's own API (sent from inside a browser page on the site, the same way you would replay a request from DevTools). `newman_*.json` are Newman run reports.
- `network/` browser network logs and session result files for the three exploratory sessions (S1, S2, S3).
- `screenshots/` named by test or bug ID.
- `recordings/` screen recording of the main bug.
- `sql/all_query_outputs.txt` every query in `sql/queries.sql` with its real PostgreSQL output.
- `automation_run_windows.txt` Playwright run from the Windows verification.
- `automation_run.txt` earlier exploratory Playwright run retained for historical evidence.
