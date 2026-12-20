# EventHive — Database Design & SQL Queries

> **Assignment Submission · Batch 8 · Assignment 3 (`ph_l2b8a3`)**  
> PostgreSQL database schema, relationship modeling, and four analytical SQL reports for EventHive.

## Project Overview
EventHive is a PostgreSQL database project for an event management and ticket booking platform.  
It stores `users`, `events`, and `bookings`, and answers practical questions such as which events have never received a booking, which upcoming `tech` events still have seats, and how much revenue popular events have generated.

The project demonstrates relational modeling (primary keys, foreign keys, `CHECK` constraints, and snapshot pricing) alongside four core SQL query patterns: joins, existence checks, filtering, and grouped aggregations.

---

## Design Considerations
- The database consists of three tables: `users`, `events`, and `bookings` inside database `ph_l2b8a3`.
- A user can book the same event more than once, and an event can receive bookings from many users.
- Both `attendee` and `organizer` roles use `CHECK` constraints instead of `ENUM` types for easier maintenance.
- Booking statuses (`confirmed`, `cancelled`) are enforced via `CHECK` constraints; cancelled bookings stay in history for auditing but are excluded from ticket sales and revenue.
- Each booking stores `total_price` as a snapshot at booking time (`NUMERIC(10, 2)`), so later ticket price changes do not alter past totals.
- Seat availability (`available_seats`) is constrained between `0` and `total_seats` (`SMALLINT`), and `total_seats` must be positive.
- Foreign keys use `ON DELETE RESTRICT` so referenced users or events cannot be accidentally wiped while bookings/events exist.
- Passwords are stored as hashes (`TEXT`), never plain text.
- Every table includes `id` (`SERIAL PRIMARY KEY`), `created_at`, and `updated_at` (`TIMESTAMPTZ NOT NULL DEFAULT NOW()`).
- SQL keywords are written in `UPPERCASE` with short table aliases (`u`, `e`, `b`) for readability.

---

## Database Tables

### Users Table
Stores account records for attendees and organizers.

Attributes:
- `id` (`SERIAL PRIMARY KEY`, auto-generated)
- `name` (`VARCHAR(100) NOT NULL`)
- `email` (`VARCHAR(150) NOT NULL UNIQUE`)
- `password` (`TEXT NOT NULL`, hashed)
- `role` (`VARCHAR(20) NOT NULL DEFAULT 'attendee'`, `CHECK` in `attendee`, `organizer`)
- `created_at`, `updated_at` (`TIMESTAMPTZ NOT NULL DEFAULT NOW()`)

---

### Events Table
Stores events created by organizers (multiple events may share the same title).

Attributes:
- `id` (`SERIAL PRIMARY KEY`, auto-generated)
- `title` (`VARCHAR(255) NOT NULL`)
- `description` (`TEXT`)
- `category` (`VARCHAR(50) NOT NULL`)
- `date` (`TIMESTAMPTZ NOT NULL`)
- `location` (`VARCHAR(100) NOT NULL`)
- `total_seats` (`SMALLINT NOT NULL`, `CHECK` `> 0`)
- `available_seats` (`SMALLINT NOT NULL`, `CHECK` `>= 0` and `<= total_seats`)
- `price` (`NUMERIC(10, 2) NOT NULL DEFAULT 0`, `CHECK` `>= 0`)
- `organizer_id` (`INT NOT NULL`, Foreign Key → `users(id)`, `ON DELETE RESTRICT`)
- `created_at`, `updated_at` (`TIMESTAMPTZ NOT NULL DEFAULT NOW()`)

---

### Bookings Table
Stores ticket reservations and links attendees to events.

Attributes:
- `id` (`SERIAL PRIMARY KEY`, auto-generated)
- `event_id` (`INT NOT NULL`, Foreign Key → `events(id)`, `ON DELETE RESTRICT`)
- `attendee_id` (`INT NOT NULL`, Foreign Key → `users(id)`, `ON DELETE RESTRICT`)
- `tickets_booked` (`INT NOT NULL`, `CHECK` `>= 1`)
- `total_price` (`NUMERIC(10, 2) NOT NULL`, `CHECK` `>= 0`, fixed at booking time)
- `status` (`VARCHAR(20) NOT NULL DEFAULT 'confirmed'`, `CHECK` in `confirmed`, `cancelled`)
- `created_at`, `updated_at` (`TIMESTAMPTZ NOT NULL DEFAULT NOW()`)

---

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| User → Events | 1:N | N:1 | An organizer can run zero or more events. Each event belongs to one organizer. |
| User → Bookings | 1:N | N:1 | A user can make zero or more bookings. Each booking belongs to one user. |
| Event → Bookings | 1:N | N:1 | An event can receive zero or more bookings. Each booking targets one event. |
| Users ↔ Events | M:N | M:N | Attendance is many-to-many through `bookings`, separate from the organizer relationship. |

---

## ERD
[EventHive ERD Diagram](https://drawsql.app/teams/walidur-tanjim/diagrams/eventhive)

---

## queries.sql Explanation

All four required queries are placed in `queries.sql` in order with exact output column aliases.

---

### Query 1: INNER JOIN — Booking History
Requirement:  
Return every booking with attendee name, event title, ticket quantity, original booking total, and status (including cancelled bookings), ordered by `booking_id` ascending.

Explanation:  
`bookings` (`b`) is joined to `users` (`u`) on `attendee_id` and to `events` (`e`) on `event_id` using `INNER JOIN`.  
Foreign key integrity ensures no valid booking is dropped, and `ORDER BY b.id ASC` preserves lowest-to-highest order.

---

### Query 2: NOT EXISTS — Events With No Booking History
Requirement:  
Find events that have never received any booking (events with only cancelled bookings still have history), ordered by `event_id` ascending.

Explanation:  
The correlated subquery checks `bookings` (`b`) for `b.event_id = e.id`.  
`NOT EXISTS` keeps only events with zero rows in `bookings`, so cancelled-only events are properly excluded.

---

### Query 3: WHERE, AND, ORDER BY — Available Tech Events
Requirement:  
List `tech` events with at least one available seat starting on or after `2027-02-01 09:00:00+06`, sorted by start time (`date`) ascending, then `id` ascending.

Explanation:  
Filters `category = 'tech'`, `available_seats >= 1`, and the fixed Dhaka cutoff `TIMESTAMPTZ '2027-02-01 09:00:00+06'` using `AND`, then orders deterministically by `date ASC, id ASC`.

---

### Query 4: GROUP BY, HAVING, COUNT, SUM — Ticket Sales and Revenue
Requirement:  
Report events with more than two `confirmed` bookings, showing `event_id`, `title`, `confirmed_bookings`, `tickets_sold`, and `revenue`, ordered by `revenue DESC, event_id ASC`.

Explanation:  
`WHERE b.status = 'confirmed'` filters out cancelled bookings before aggregation.  
`GROUP BY e.id, e.title` keeps duplicate titles separate, `HAVING COUNT(b.id) > 2` enforces the threshold, and `SUM` computes total tickets and revenue.

---

## Key Features
- Clean three-table PostgreSQL schema with explicit named `CHECK` constraints
- Historical price snapshot in `bookings.total_price`
- Exact required output columns for all four queries (`queries.sql`)
- Safe `ON DELETE RESTRICT` referential integrity

---

## Viva Video
[EventHive Viva Video](https://drive.google.com/drive/folders/1Q4t7vMEPGQ4-JeeQyS-jPLoXbcbtIXCM?usp=drive_link)

---

## Conclusion
EventHive models event ticketing cleanly with `users`, `events`, and `bookings`, using constraints to protect seat/price integrity and SQL joins, subqueries, and aggregations to produce accurate business reports.