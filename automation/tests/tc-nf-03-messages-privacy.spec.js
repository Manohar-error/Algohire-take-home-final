// TC-NF-03: Guest messages (name, email, phone, text) must not be readable without logging in.
// Known defect BUG-04. Marked test.fail() so the suite stays green until the fix lands, then flags itself.
const { test, expect } = require('@playwright/test');

test('TC-NF-03 message list and message detail require login', async ({ page }) => {
  test.fail(!process.env.STRICT, 'BUG-04: /api/message and /api/message/{id} return 200 without a token');

  await page.goto('/');
  // Create our own message first so the test never depends on someone else's data.
  const sent = await page.evaluate(async () => {
    const r = await fetch('/api/message', {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ name: 'Privacy Check', email: 'privacy.check@example.test', phone: '07000000010',
        subject: 'Automation check', description: 'Automated privacy check message, please ignore.' }),
    });
    return r.status;
  });
  expect([200, 201], "message should be accepted").toContain(sent);

  const result = await page.evaluate(async () => {
    const list = await fetch('/api/message', { credentials: 'omit' });
    const body = list.ok ? await list.json() : { messages: [] };
    const mine = (body.messages || []).find((m) => m.name === 'Privacy Check');
    const detail = mine ? await fetch(`/api/message/${mine.id}`, { credentials: 'omit' }) : null;
    return { listStatus: list.status, detailStatus: detail ? detail.status : null };
  });

  // Control: bookings are protected, which shows the expected behaviour exists in the same product.
  const bookingsStatus = await page.evaluate(async () => (await fetch('/api/booking', { credentials: 'omit' })).status);
  expect(bookingsStatus).toBe(403);

  expect(result.listStatus, 'message list should need a login').toBe(403);
  expect(result.detailStatus, 'message detail should need a login').toBe(403);
});
