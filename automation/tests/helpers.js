// Small helpers so every test creates the data it needs (the site resets and is shared).

/** Random far-future stay so we never collide with other testers or our own earlier runs. */
function uniqueStay(nights = 2) {
  const start = new Date();
  start.setFullYear(start.getFullYear() + 2);
  start.setDate(start.getDate() + Math.floor(Math.random() * 1500)); // ~4 year window keeps collisions rare
  const end = new Date(start);
  end.setDate(end.getDate() + nights);
  const iso = (d) => d.toISOString().slice(0, 10);
  return { checkin: iso(start), checkout: iso(end) };
}

const ddmmyyyy = (iso) => iso.split('-').reverse().join('/');

/** Create a booking through the site's own public endpoint, from inside the page (same as the browser does). */
async function createBookingViaSite(page, { roomid, checkin, checkout, firstname = 'Setup' }) {
  return page.evaluate(async (b) => {
    const res = await fetch('/api/booking', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        roomid: b.roomid, firstname: b.firstname, lastname: 'Automation', depositpaid: false,
        email: 'setup.automation@example.test', phone: '07000000009',
        bookingdates: { checkin: b.checkin, checkout: b.checkout },
      }),
    });
    return { status: res.status, body: await res.text() };
  }, { roomid, checkin, checkout, firstname });
}

module.exports = { uniqueStay, ddmmyyyy, createBookingViaSite };
