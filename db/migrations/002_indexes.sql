-- 002_indexes.sql
-- Index chosen to optimize:
--
-- SELECT org_id, status, COUNT(*), SUM(amount)
-- FROM hotel_bookings
-- WHERE city = 'delhi'
--   AND created_at >= NOW() - INTERVAL '30 days'
-- GROUP BY org_id, status;
--
-- Rationale (see README.md for full explanation):
-- - city is an equality filter -> leading column of the composite index.
-- - created_at is a range filter -> second column, so Postgres can do a
--   single index range scan instead of a full scan + filter.
-- - org_id, status, amount are added via INCLUDE so the index itself
--   contains everything the query needs (index-only scan), avoiding
--   heap fetches for every matching row.
CREATE INDEX IF NOT EXISTS idx_hotel_bookings_city_created_at
    ON hotel_bookings (city, created_at DESC)
    INCLUDE (org_id, status, amount);

-- Supporting index for the booking_events -> hotel_bookings join/lookup path.
CREATE INDEX IF NOT EXISTS idx_booking_events_booking_id
    ON booking_events (booking_id);
