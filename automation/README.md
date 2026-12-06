# Automation (bonus)

Three test cases from the spreadsheet automated with Playwright, plus a Newman runner for the chained API flow.

| Test | Spreadsheet ID | What it proves |
|---|---|---|
| `tests/tc-fn-01-guest-booking.spec.js` | TC-FN-01 | A guest can book free dates. Asserts the request the button really sends, the 201, the confirmation text, and that the room calendar feed now blocks those dates. |
| `tests/tc-fn-02-availability-search.spec.js` | TC-FN-02 | Search must not offer a room booked for part of the range. Creates its own booking first. **Known bug BUG-01.** |
| `tests/tc-nf-03-messages-privacy.spec.js` | TC-NF-03 | Message list and detail must need login. Creates its own message first, uses bookings as a control. **Known bug BUG-04.** |
| `run-api.js` | Part 4 chain | Runs folder "1 Chained flow" of `../api/collection.json` with Newman. |

## Setup and run

```bash
npm install
npx playwright install chromium
npm run test:ui          # Playwright, no credentials needed
npm run report           # open the HTML report
RB_USERNAME=<user> RB_PASSWORD=<pass> npm run test:api
```

Optional: `SITE_URL` to point the UI tests at a local copy of restful-booker-platform; `RB_BASE_URL` for a local Restful-booker.

## Design choices

- **Locators:** roles and accessible names (`getByRole('button', { name: 'Reserve Now' })`) and stable `name` attributes on inputs. No CSS position or generated class names.
- **Own data:** every test creates the booking or message it needs, with random dates two to six years ahead, because the site is shared and resets.
- **Assert the server, not just the screen:** TC-FN-01 waits for the real POST and checks its body and status, then checks the public calendar feed.
- **Known bugs:** TC-FN-02 and TC-NF-03 are wrapped in `test.fail()` with the bug ID. The suite stays green while the bug exists and turns red the day it is fixed. Run with `STRICT=1` to switch that off and see the real assertion failing:
  ```bash
  STRICT=1 npx playwright test --retries=0
  ```
  I use this to prove each test fails for the right reason. Two of them were failing on setup at first (a 201 vs 200 assumption, and a date collision), which strict mode exposed.
- **Retries:** one retry with trace and video on failure, for network blips on a shared environment. A test that only passes on retry is a flaky test to fix, not a pass.
- **Credentials:** none needed for the UI tests. The API runner reads `RB_USERNAME` and `RB_PASSWORD` from the environment and passes them to Newman in memory.

Latest Windows run output: `../evidence/automation_run_windows.txt`.
