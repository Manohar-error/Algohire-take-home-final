-- =====================================================================
-- Part 5: SQL data verification
-- Run schema_and_data.sql first. PostgreSQL 16. "Now" = 2026-03-01 00:00.
-- Real outputs for every query are in evidence/sql/ (same IDs as below).
-- =====================================================================


-- =====================================================================
-- 1. REQUIRED QUERIES
-- =====================================================================

-- Q1. Every room with its number of confirmed bookings and total booked value, 0 when it has none.
--     I lower() the status because booking 8 is stored as 'Confirmed'. Leaving it out would
--     quietly drop a real booking from room 201's numbers (see D07).
SELECT r.id,
       r.room_number,
       r.room_type,
       COUNT(b.id)                    AS confirmed_bookings,
       COALESCE(SUM(b.totalprice), 0) AS total_booked_value
FROM rooms r
LEFT JOIN bookings b
       ON b.room_id = r.id
      AND LOWER(b.status) = 'confirmed'
GROUP BY r.id, r.room_number, r.room_type
ORDER BY r.id;

-- Q1b. Same thing with a strict status match, to show how much the casing problem changes the answer.
SELECT r.id, r.room_number, COUNT(b.id) AS confirmed_bookings, COALESCE(SUM(b.totalprice), 0) AS total_booked_value
FROM rooms r
LEFT JOIN bookings b ON b.room_id = r.id AND b.status = 'confirmed'
GROUP BY r.id, r.room_number
ORDER BY r.id;


-- Q2. Guests with more than one booking (by guest id), using GROUP BY and HAVING.
SELECT g.id, g.firstname, g.lastname, g.email, COUNT(b.id) AS bookings
FROM guests g
JOIN bookings b ON b.guest_id = g.id
GROUP BY g.id, g.firstname, g.lastname, g.email
HAVING COUNT(b.id) > 1
ORDER BY bookings DESC, g.id;

-- Q2b. Same question grouped by the real person (lower-cased email). Rahul Verma exists twice
--      (guest 1 and guest 4), so per-person he actually has 3 bookings, not 2.
SELECT LOWER(g.email) AS person_email, STRING_AGG(DISTINCT g.id::TEXT, ',') AS guest_ids, COUNT(b.id) AS bookings
FROM guests g
JOIN bookings b ON b.guest_id = g.id
GROUP BY LOWER(g.email)
HAVING COUNT(b.id) > 1
ORDER BY bookings DESC;


-- Q3. Rooms free for every night from 2026-03-12 to the morning of 2026-03-14 (nights of the 12th and 13th).
--     A booking blocks the room if it starts before the 14th and ends after the 12th. Checkout day is free,
--     so a booking ending on the 12th does not block. Cancelled bookings do not block.
--     I only count bookings with checkout > checkin, because booking 3 has its dates reversed
--     and would otherwise behave unpredictably.
SELECT r.id, r.room_number, r.room_type, r.price_per_night
FROM rooms r
WHERE NOT EXISTS (
    SELECT 1
    FROM bookings b
    WHERE b.room_id = r.id
      AND LOWER(b.status) <> 'cancelled'
      AND b.checkout > b.checkin
      AND b.checkin  < DATE '2026-03-14'
      AND b.checkout > DATE '2026-03-12'
)
ORDER BY r.id;
-- Note: rooms 5 (price NULL) and 7 (price 0) come back as free, but I would not sell them until
-- their price is fixed (D10, D11).


-- Q4. Nights booked per room in March 2026. Stays are clipped to March, so a stay crossing into April
--     only counts its March nights. Cancelled and reversed-date bookings are excluded.
--     LEFT JOIN keeps rooms with 0 nights; the orphan booking for room 9 is listed separately below.
--     The CASE matters: Postgres LEAST/GREATEST skip NULLs, so without it an empty room shows 31 nights.
--     My first version had exactly that bug.
SELECT r.id, r.room_number,
       COALESCE(SUM(
           CASE WHEN b.id IS NULL THEN 0
                ELSE GREATEST(0, LEAST(b.checkout, DATE '2026-04-01') - GREATEST(b.checkin, DATE '2026-03-01'))
           END
       ), 0) AS nights_in_march
FROM rooms r
LEFT JOIN bookings b
       ON b.room_id = r.id
      AND LOWER(b.status) <> 'cancelled'
      AND b.checkout > b.checkin
GROUP BY r.id, r.room_number
ORDER BY r.id;

-- Q4b. March nights sitting on bookings whose room does not exist (would vanish from Q4 silently).
SELECT b.room_id AS missing_room_id, SUM(LEAST(b.checkout, DATE '2026-04-01') - GREATEST(b.checkin, DATE '2026-03-01')) AS nights_in_march
FROM bookings b
LEFT JOIN rooms r ON r.id = b.room_id
WHERE r.id IS NULL AND b.checkout > b.checkin AND LOWER(b.status) <> 'cancelled'
GROUP BY b.room_id;


-- =====================================================================
-- 2. DATA AUDIT
-- Format for each: what it is / likely app bug / constraint that would have stopped it.
-- =====================================================================

-- D01. Same room double booked: two confirmed, overlapping stays in room 1 (bookings 1 and 2).
--   App bug: no overlap check when saving, or a race where two requests both passed the check.
--   Prevent: EXCLUDE USING gist (room_id WITH =, daterange(checkin, checkout) WITH &&) WHERE (status = 'confirmed')
SELECT a.id AS booking_a, b.id AS booking_b, a.room_id, a.checkin AS a_in, a.checkout AS a_out, b.checkin AS b_in, b.checkout AS b_out
FROM bookings a
JOIN bookings b ON a.room_id = b.room_id AND a.id < b.id
WHERE LOWER(a.status) = 'confirmed' AND LOWER(b.status) = 'confirmed'
  AND a.checkout > a.checkin AND b.checkout > b.checkin
  AND a.checkin < b.checkout AND b.checkin < a.checkout;

-- D02. Checkout before checkin (booking 3) or zero-night stay (booking 4).
--   App bug: date fields validated separately, never against each other.
--   Prevent: CHECK (checkout > checkin)
SELECT id, room_id, checkin, checkout, checkout - checkin AS nights, totalprice
FROM bookings
WHERE checkout <= checkin;

-- D03. Bookings pointing at a room or guest that does not exist (booking 6 -> room 9, booking 7 -> guest 42).
--   App bug: ids taken from the request body and never looked up; or a room/guest hard-deleted later.
--   Prevent: FOREIGN KEY (room_id) REFERENCES rooms(id), FOREIGN KEY (guest_id) REFERENCES guests(id)
SELECT b.id, b.room_id, (r.id IS NULL) AS room_missing, b.guest_id, (g.id IS NULL) AS guest_missing
FROM bookings b
LEFT JOIN rooms r  ON r.id = b.room_id
LEFT JOIN guests g ON g.id = b.guest_id
WHERE r.id IS NULL OR g.id IS NULL;

-- D04. Payments for a booking that does not exist (payment 7 -> booking 15). Money with no booking behind it.
--   App bug: payment saved before/without the booking commit, or booking deleted after payment.
--   Prevent: FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE RESTRICT
SELECT p.* FROM payments p LEFT JOIN bookings b ON b.id = p.booking_id WHERE b.id IS NULL;

-- D05. Messages from a guest that does not exist (message 3 -> guest 99, a refund request nobody can answer).
--   App bug: guest id trusted from the client, or guest record removed.
--   Prevent: FOREIGN KEY (guest_id) REFERENCES guests(id)
SELECT m.* FROM messages m LEFT JOIN guests g ON g.id = m.guest_id WHERE g.id IS NULL;

-- D06. Guest charged twice for one booking (payments 2 and 3, same amount, same minute, booking 2).
--   App bug: double click on Pay or a retry without an idempotency key.
--   Prevent: UNIQUE (booking_id, kind) WHERE status = 'captured'  (partial unique index), plus idempotency keys
SELECT booking_id, kind, COUNT(*) AS captured_charges, SUM(amount) AS total_charged, MIN(paid_at), MAX(paid_at)
FROM payments
WHERE status = 'captured'
GROUP BY booking_id, kind
HAVING COUNT(*) > 1;

-- D07. Status values outside the expected set or in the wrong case ('Confirmed' on booking 8).
--   App bug: status typed in free text, or a second code path writing its own spelling.
--   Prevent: CHECK (status IN ('confirmed','cancelled')) or a status enum / lookup table
SELECT status, COUNT(*) FROM bookings GROUP BY status ORDER BY status;
SELECT id, status FROM bookings WHERE status NOT IN ('confirmed', 'cancelled');

-- D08. Captured amount does not match what the booking says it costs (booking 8: price 21000, charged 25000;
--      booking 2: price 7500, charged 15000 because of D06).
--   App bug: price recalculated at payment time with different rates, or manual charge.
--   Prevent: trigger that rejects a capture whose running total exceeds bookings.totalprice
SELECT b.id, b.totalprice, SUM(p.amount) AS captured, SUM(p.amount) - b.totalprice AS difference
FROM bookings b
JOIN payments p ON p.booking_id = b.id AND p.status = 'captured'
GROUP BY b.id, b.totalprice
HAVING SUM(p.amount) <> b.totalprice;

-- D09. totalprice does not equal nights x room price (booking 8: 3 x 6500 = 19500, stored 21000;
--      booking 4: 0 nights but 3800; booking 3: negative nights).
--   App bug: price typed by client and trusted, or room price changed after booking without a stored rate.
--   Prevent: store nightly_rate on the booking and CHECK (totalprice = nightly_rate * (checkout - checkin))
SELECT b.id, b.room_id, b.checkout - b.checkin AS nights, r.price_per_night,
       (b.checkout - b.checkin) * r.price_per_night AS expected_total, b.totalprice
FROM bookings b
JOIN rooms r ON r.id = b.room_id
WHERE b.totalprice IS DISTINCT FROM (b.checkout - b.checkin) * r.price_per_night;

-- D10. Rooms with no price or a zero price (room 5 NULL, room 7 = 0). Either is unsellable or free.
--   App bug: room form allows empty price; 0 used as a placeholder.
--   Prevent: price_per_night INT NOT NULL CHECK (price_per_night > 0)
SELECT * FROM rooms WHERE price_per_night IS NULL OR price_per_night <= 0;

-- D11. Two rooms share number 101 (rooms 1 and 6, different types). Staff saying "room 101" is ambiguous.
--   App bug: room number not checked for uniqueness on create/edit.
--   Prevent: UNIQUE (room_number)
SELECT room_number, COUNT(*), STRING_AGG(id || ':' || room_type, ', ') AS rooms
FROM rooms GROUP BY room_number HAVING COUNT(*) > 1;

-- D12. Duplicate guest: same person stored twice with different email casing (guests 1 and 4).
--   App bug: email compared case-sensitively on signup; no "find existing guest" step.
--   Prevent: UNIQUE index on LOWER(email) (or CITEXT column with UNIQUE)
SELECT LOWER(email) AS email, COUNT(*), STRING_AGG(id::TEXT, ',') AS guest_ids, STRING_AGG(DISTINCT phone, ',') AS phones
FROM guests GROUP BY LOWER(email) HAVING COUNT(*) > 1;

-- D13. Invalid email (guest 5 has no @) and missing phone (guest 3). We cannot contact these guests.
--   App bug: no format validation on the server; phone optional in one form and required in another.
--   Prevent: CHECK (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'), phone NOT NULL if contact is required
SELECT id, firstname, lastname, email, phone
FROM guests
WHERE email !~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' OR phone IS NULL;

-- D14. Cancelled booking still holding a captured payment with no refund (booking 9, 7600).
--   App bug: cancellation flow updates status but never triggers the refund.
--   Prevent: a refund row required in the same transaction as the cancel (trigger or service-level rule), and a nightly reconciliation check
SELECT b.id, b.status, p.id AS payment_id, p.amount, p.status AS payment_status
FROM bookings b
JOIN payments p ON p.booking_id = b.id
WHERE LOWER(b.status) = 'cancelled' AND p.status = 'captured'
  AND NOT EXISTS (SELECT 1 FROM payments r WHERE r.booking_id = b.id AND r.kind = 'refund');

-- D15. depositpaid = TRUE but no captured payment (booking 7 none at all, booking 11 only a failed one).
--      Booking 11 is also still 'confirmed' even though its only payment failed.
--   App bug: depositpaid set from the client or set before the payment result came back.
--   Prevent: derive depositpaid from payments (view or trigger) instead of storing a separate flag
SELECT b.id, b.status, b.depositpaid,
       COUNT(p.id) FILTER (WHERE p.status = 'captured') AS captured,
       COUNT(p.id) FILTER (WHERE p.status = 'failed')   AS failed
FROM bookings b
LEFT JOIN payments p ON p.booking_id = b.id
WHERE b.depositpaid
GROUP BY b.id, b.status, b.depositpaid
HAVING COUNT(p.id) FILTER (WHERE p.status = 'captured') = 0;

-- D16. Events in an impossible order: payment before its booking existed (payment 9 at 08:40, booking 6 at 08:45),
--      booking or message before the guest existed (guest 8 created 02-25, booking 9 and message 4 on 02-22),
--      booking created after the stay had already started (booking 5).
--   App bug: timestamps set by the client or in different time zones; guest record recreated/overwritten.
--   Prevent: created_at DEFAULT now() set by the server only, plus trigger checks on paid_at >= booking.created_at
SELECT 'payment before booking' AS problem, p.id AS row_id, p.paid_at AS event_time, b.created_at AS should_be_after
FROM payments p JOIN bookings b ON b.id = p.booking_id WHERE p.paid_at < b.created_at
UNION ALL
SELECT 'booking before guest existed', b.id, b.created_at, g.created_at::timestamp
FROM bookings b JOIN guests g ON g.id = b.guest_id WHERE b.created_at::date < g.created_at
UNION ALL
SELECT 'message before guest existed', m.id, m.created_at, g.created_at::timestamp
FROM messages m JOIN guests g ON g.id = m.guest_id WHERE m.created_at::date < g.created_at
UNION ALL
SELECT 'booking made after checkin date', b.id, b.created_at, b.checkin::timestamp
FROM bookings b WHERE b.created_at::date > b.checkin
ORDER BY 1, 2;

-- D17. Confirmed booking whose only payment failed (booking 11). The room is held but nobody paid.
--   App bug: booking confirmed before the payment provider replied.
--   Prevent: status moves to 'confirmed' only on a captured payment (state machine), CHECK in a trigger
SELECT b.id, b.status, p.status AS payment_status
FROM bookings b JOIN payments p ON p.booking_id = b.id
WHERE LOWER(b.status) = 'confirmed'
GROUP BY b.id, b.status, p.status
HAVING BOOL_AND(p.status = 'failed');

-- D18. Unread messages older than a week as of "now" (message 2, 'Parking', waiting 26 days).
--      Message 3 'Refund request' is also unread (6 days) and belongs to a guest who does not exist (D05).
--   Not corrupt data, but an operational problem the admin inbox should surface.
--   Prevent: not a constraint; an SLA alert or dashboard filter
SELECT id, guest_id, subject, created_at, TIMESTAMP '2026-03-01 00:00' - created_at AS waiting
FROM messages
WHERE NOT is_read AND created_at < TIMESTAMP '2026-03-01 00:00' - INTERVAL '7 days';


-- =====================================================================
-- 3. FROM DATA TO API  (requests and responses saved in evidence/api)
-- Problem D02 (checkout before checkin): Restful-booker ACCEPTS it.
--   POST /booking with checkin 2027-02-10, checkout 2027-02-05 -> 200, stored as sent.
--   Evidence: evidence/api/API-07_create_checkout_before_checkin.txt
-- Problem D09 (price not tied to nights, here negative): Restful-booker ACCEPTS it.
--   POST /booking with totalprice -500 -> 200. And totalprice "one hundred" -> 200 with totalprice null.
--   Evidence: evidence/api/API-08_create_negative_price.txt, API-09_create_wrong_types.txt
-- Bonus, D03 (booking for a room that does not exist) on the website's own API:
--   POST https://automationintesting.online/api/booking with roomid 99999 -> 201 Created.
--   Evidence: evidence/api/SITE-13_nonexistent_room.txt
-- Bonus, D15 (deposit flag not backed by a payment): the website's API lets a guest send depositpaid true.
--   Evidence: evidence/api/SITE-11_client_sets_depositpaid_true.txt
-- =====================================================================


-- =====================================================================
-- 4. CONSTRAINTS I WOULD ADD (one script, for the developer ticket)
-- =====================================================================
-- CREATE EXTENSION IF NOT EXISTS btree_gist;
-- ALTER TABLE bookings ADD CONSTRAINT chk_dates CHECK (checkout > checkin);
-- ALTER TABLE bookings ADD CONSTRAINT chk_status CHECK (status IN ('confirmed','cancelled'));
-- ALTER TABLE bookings ADD CONSTRAINT fk_room  FOREIGN KEY (room_id)  REFERENCES rooms(id);
-- ALTER TABLE bookings ADD CONSTRAINT fk_guest FOREIGN KEY (guest_id) REFERENCES guests(id);
-- ALTER TABLE bookings ADD CONSTRAINT no_overlap EXCLUDE USING gist
--       (room_id WITH =, daterange(checkin, checkout) WITH &&) WHERE (status = 'confirmed');
-- ALTER TABLE payments ADD CONSTRAINT fk_booking FOREIGN KEY (booking_id) REFERENCES bookings(id);
-- CREATE UNIQUE INDEX one_capture_per_booking ON payments (booking_id, kind) WHERE status = 'captured';
-- ALTER TABLE messages ADD CONSTRAINT fk_msg_guest FOREIGN KEY (guest_id) REFERENCES guests(id);
-- ALTER TABLE rooms ADD CONSTRAINT uq_room_number UNIQUE (room_number);
-- ALTER TABLE rooms ALTER COLUMN price_per_night SET NOT NULL;
-- ALTER TABLE rooms ADD CONSTRAINT chk_price CHECK (price_per_night > 0);
-- CREATE UNIQUE INDEX uq_guest_email ON guests (LOWER(email));
-- ALTER TABLE guests ADD CONSTRAINT chk_email CHECK (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$');
-- Every one of these fails on the current data, which is the point: the data has to be cleaned first.
