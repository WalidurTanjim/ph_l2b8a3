-- Create database "ph_l2b8a3"
-- CREATE DATABASE ph_l2b8a3;

-- Create 3 tables "users", "events", "bookings"
-- "users" table
CREATE TABLE IF NOT EXISTS users(
     id SERIAL PRIMARY KEY,
     name VARCHAR(100) NOT NULL,
     email VARCHAR(150) NOT NULL UNIQUE,
     password TEXT NOT NULL,
     role VARCHAR(20) NOT NULL DEFAULT 'attendee'
     CONSTRAINT users_role_check CHECK ( role IN ('attendee', 'organizer')),
     created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
     updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- "events" table
CREATE TABLE IF NOT EXISTS events(
     id SERIAL PRIMARY KEY,
     title VARCHAR(255) NOT NULL,
     description TEXT,
     category VARCHAR(50) NOT NULL,
     date TIMESTAMPTZ NOT NULL,
     location VARCHAR(100) NOT NULL,
     total_seats SMALLINT NOT NULL 
     CONSTRAINT events_total_seats CHECK ( total_seats > 0 ),
     available_seats SMALLINT NOT NULL
     CONSTRAINT events_available_seats CHECK ( available_seats >= 0 AND available_seats <= total_seats ),
     price NUMERIC(10, 2) NOT NULL DEFAULT 0
     CONSTRAINT events_price_per_ticket CHECK ( price >= 0 ),
     organizer_id INT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
     created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
     updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- "bookings" table
CREATE TABLE IF NOT EXISTS bookings(
     id SERIAL PRIMARY KEY,
     event_id INT NOT NULL REFERENCES events(id) ON DELETE RESTRICT,
     attendee_id INT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
     tickets_booked INT NOT NULL
     CONSTRAINT bookings_tickets_booked_quantity CHECK ( tickets_booked >= 1 ),
     total_price NUMERIC(10, 2) NOT NULL
     CONSTRAINT bookings_total_price CHECK ( total_price >= 0 ),
     status VARCHAR(20) NOT NULL DEFAULT 'confirmed'
     CONSTRAINT bookings_status CHECK ( status IN ('confirmed', 'cancelled')),
     created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
     updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- QUERY 1:
SELECT
    b.id AS booking_id,
    u.name AS attendee_name,
    b.event_id,
    e.title AS event_title,
    b.tickets_booked,
    b.total_price,
    b.status
FROM bookings AS b
INNER JOIN users AS u ON b.attendee_id = u.id
INNER JOIN events AS e ON b.event_id = e.id
ORDER BY b.id ASC;

-- QUERY 2:
SELECT
    e.id AS event_id,
    e.title,
    e.category
FROM events AS e
WHERE NOT EXISTS (
    SELECT 1
    FROM bookings AS b
    WHERE b.event_id = e.id
)
ORDER BY e.id ASC;

-- QUERY 3:
SELECT
    id AS event_id,
    title,
    available_seats,
    price
FROM events
WHERE category = 'tech'
  AND available_seats >= 1
  AND date >= TIMESTAMPTZ '2027-02-01 09:00:00+06'
ORDER BY date ASC, id ASC;

-- QUERY 4:
SELECT
    e.id AS event_id,
    e.title,
    COUNT(b.id) AS confirmed_bookings,
    SUM(b.tickets_booked) AS tickets_sold,
    SUM(b.total_price) AS revenue
FROM events AS e
INNER JOIN bookings AS b
    ON e.id = b.event_id
WHERE b.status = 'confirmed'
GROUP BY e.id, e.title
HAVING COUNT(b.id) > 2
ORDER BY revenue DESC, e.id ASC;
