-- seed_data.sql
-- Generates 150 hotel_bookings across multiple orgs, cities, and statuses,
-- with created_at spread over the last 90 days (so the "last 30 days"
-- query in the assessment has a realistic mix of matching / non-matching rows),
-- plus booking_events for roughly 60% of bookings.

-- Fixed set of organizations (reused so GROUP BY org_id has real duplicates)
CREATE TEMP TABLE tmp_orgs (org_id UUID);
INSERT INTO tmp_orgs (org_id) VALUES
    ('11111111-1111-1111-1111-111111111111'),
    ('22222222-2222-2222-2222-222222222222'),
    ('33333333-3333-3333-3333-333333333333'),
    ('44444444-4444-4444-4444-444444444444');

CREATE TEMP TABLE tmp_cities (city TEXT);
INSERT INTO tmp_cities (city) VALUES
    ('delhi'), ('mumbai'), ('pune'), ('bangalore'), ('hyderabad');

CREATE TEMP TABLE tmp_statuses (status TEXT);
INSERT INTO tmp_statuses (status) VALUES
    ('confirmed'), ('cancelled'), ('completed'), ('pending');

-- Insert 150 hotel_bookings
INSERT INTO hotel_bookings (id, org_id, hotel_id, city, checkin_date, checkout_date, amount, status, created_at)
SELECT
    uuid_generate_v4(),
    (SELECT org_id FROM tmp_orgs ORDER BY random() LIMIT 1),
    'HOTEL-' || LPAD((floor(random() * 40) + 1)::text, 3, '0'),
    (SELECT city FROM tmp_cities ORDER BY random() LIMIT 1),
    (CURRENT_DATE + (floor(random() * 60))::int),
    (CURRENT_DATE + (floor(random() * 60) + floor(random() * 5) + 1)::int),
    round((random() * 15000 + 1500)::numeric, 2),
    (SELECT status FROM tmp_statuses ORDER BY random() LIMIT 1),
    now() - (floor(random() * 90) || ' days')::interval
FROM generate_series(1, 150);

-- Insert booking_events for ~60% of bookings (1-3 events each)
INSERT INTO booking_events (booking_id, event_type, payload, created_at)
SELECT
    b.id,
    (ARRAY['booking_created', 'payment_received', 'checked_in', 'checked_out', 'cancelled'])[floor(random() * 5) + 1],
    jsonb_build_object('note', 'seed event', 'source', 'seed_data.sql'),
    b.created_at + (floor(random() * 5) || ' hours')::interval
FROM hotel_bookings b
CROSS JOIN generate_series(1, (floor(random() * 3) + 1)::int)
WHERE random() < 0.6;

DROP TABLE tmp_orgs;
DROP TABLE tmp_cities;
DROP TABLE tmp_statuses;
