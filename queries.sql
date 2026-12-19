-- =====================================================================
-- EventHive · B8A3 · queries.sql  (PostgreSQL)
-- =====================================================================

-- ---------------------------------------------------------------------
-- Query 1 · Booking history
-- INNER JOIN across bookings, users and events. Cancelled bookings included.
-- ---------------------------------------------------------------------
SELECT
    b.id             AS booking_id,
    u.name           AS attendee_name,
    e.id             AS event_id,
    e.title          AS event_title,
    b.tickets_booked AS tickets_booked,
    b.total_price    AS total_price,
    b.status         AS status
FROM bookings AS b
INNER JOIN users  AS u ON u.id = b.attendee_id
INNER JOIN events AS e ON e.id = b.event_id
ORDER BY b.id ASC;

-- ---------------------------------------------------------------------
-- Query 2 · Events with no booking history
-- NOT EXISTS: any booking (even cancelled) counts as history.
-- ---------------------------------------------------------------------
SELECT
    e.id       AS event_id,
    e.title    AS title,
    e.category AS category
FROM events AS e
WHERE NOT EXISTS (
    SELECT 1
    FROM bookings AS b
    WHERE b.event_id = e.id
)
ORDER BY e.id ASC;

-- ---------------------------------------------------------------------
-- Query 3 · Available tech events
-- Fixed cutoff: 2027-02-01 09:00 Dhaka time (UTC+06).
-- ---------------------------------------------------------------------
SELECT
    e.id              AS event_id,
    e.title           AS title,
    e.available_seats AS available_seats,
    e.price           AS price
FROM events AS e
WHERE e.category = 'tech'
  AND e.available_seats >= 1
  AND e.date >= TIMESTAMPTZ '2027-02-01 09:00:00+06'
ORDER BY e.date ASC, e.id ASC;

-- ---------------------------------------------------------------------
-- Query 4 · Ticket sales and revenue
-- Only confirmed bookings; only events with more than two of them.
-- Grouped by event id (not title) so same-title events stay separate.
-- ---------------------------------------------------------------------
SELECT
    e.id                  AS event_id,
    e.title               AS title,
    COUNT(b.id)           AS confirmed_bookings,
    SUM(b.tickets_booked) AS tickets_sold,
    SUM(b.total_price)    AS revenue
FROM events AS e
INNER JOIN bookings AS b ON b.event_id = e.id
WHERE b.status = 'confirmed'
GROUP BY e.id, e.title
HAVING COUNT(b.id) > 2
ORDER BY revenue DESC, e.id ASC;
