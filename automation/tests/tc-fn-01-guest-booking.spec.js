// TC-FN-01: A guest can book free dates, and those dates then show as unavailable.
const { test, expect } = require('@playwright/test');
const { uniqueStay } = require('./helpers');

test('TC-FN-01 guest books free dates and the room calendar blocks them', async ({ page }) => {
  const stay = uniqueStay(2);
  const roomId = 2;

  await page.goto(`/reservation/${roomId}?checkin=${stay.checkin}&checkout=${stay.checkout}`);
  await expect(page.getByRole('heading', { level: 1 })).toContainText('Room');

  await page.getByRole('button', { name: 'Reserve Now' }).click();
  await page.locator('input[name="firstname"]').fill('Testy');
  await page.locator('input[name="lastname"]').fill('Mcqaface');
  await page.locator('input[name="email"]').fill('testy.mcqaface@example.test');
  await page.locator('input[name="phone"]').fill('07000000001');

  // Watch the real request the button sends, so we assert on what the server got, not just on the screen.
  const bookingResponse = page.waitForResponse((r) => r.url().includes('/booking') && r.request().method() === 'POST');
  await page.getByRole('button', { name: 'Reserve Now' }).click();
  const res = await bookingResponse;

  expect(res.status(), 'server should create the booking').toBe(201);
  const sent = res.request().postDataJSON();
  expect(sent.bookingdates).toEqual({ checkin: stay.checkin, checkout: stay.checkout });
  expect(sent.roomid).toBe(roomId);

  await expect(page.getByText('Booking Confirmed')).toBeVisible();
  await expect(page.getByText(`${stay.checkin} - ${stay.checkout}`)).toBeVisible();

  // Integration check: the public calendar feed now marks these nights as unavailable.
  const report = await page.evaluate(async (id) => (await fetch(`/api/report/room/${id}`)).json(), roomId);
  const entries = report.report || report;
  expect(entries).toContainEqual(expect.objectContaining({ start: stay.checkin, end: stay.checkout, title: 'Unavailable' }));
});
