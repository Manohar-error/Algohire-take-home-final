// TC-FN-02: The home page availability search must not offer a room that is booked for any night in the range.
// Known defect BUG-01: the search only excludes bookings that sit fully inside the searched dates.
// test.fail() keeps the suite honest: it passes while the bug exists and turns red once the bug is fixed,
// which is our cue to remove the annotation.
const { test, expect } = require('@playwright/test');
const { uniqueStay, ddmmyyyy, createBookingViaSite } = require('./helpers');

test('TC-FN-02 search hides a room already booked for part of the range', async ({ page }) => {
  test.fail(!process.env.STRICT, 'BUG-01: room still offered when an existing stay overlaps the search');

  const roomId = 1; // Single, always among the 3 rooms the home page renders (see BUG-05)
  const booked = uniqueStay(5);
  await page.goto('/');
  const setup = await createBookingViaSite(page, { roomid: roomId, ...booked });
  expect(setup.status, `setup booking for room ${roomId} ${booked.checkin}..${booked.checkout} failed: ${setup.body}`).toBe(201);

  // search for one night in the middle of that stay
  const mid = new Date(booked.checkin); mid.setDate(mid.getDate() + 2);
  const next = new Date(mid); next.setDate(next.getDate() + 1);
  const [sIn, sOut] = [mid, next].map((d) => d.toISOString().slice(0, 10));

  const dateInputs = page.locator('#booking input.form-control');
  for (const [i, value] of [[0, sIn], [1, sOut]]) {
    await dateInputs.nth(i).click();
    await dateInputs.nth(i).press('ControlOrMeta+a');
    await dateInputs.nth(i).pressSequentially(ddmmyyyy(value));
    await page.keyboard.press('Escape');
  }
  const search = page.waitForResponse((r) => r.url().includes('/room?checkin='));
  await page.getByRole('button', { name: /check availability/i }).click();
  await search;

  await expect(page.locator(`a[href*="/reservation/${roomId}?"]`), 'booked room must not be offered').toHaveCount(0);
});
