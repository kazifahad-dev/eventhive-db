# EventHive Event Booking System

## Project Overview

EventHive is a PostgreSQL database project for an event booking platform.
It stores users, events and bookings, and answers practical questions for an organizer, such as which events have never received a booking and how much each popular event has earned.

One booking can cover several tickets, and cancelling a booking releases its seats while the record stays in the booking history. The reports account for both rules.

The project shows relational design (primary keys, foreign keys, constraints, triggers) together with the four core SQL query types: joins, existence checks, filtering and grouping.

## Design Considerations

- The database has three tables: `users`, `events` and `bookings`.
- One user can book the same event more than once, and one event can be booked by many users. So there is no unique constraint on `(event_id, attendee_id)`.
- Different events can share a title, so `title` is not unique.
- Roles and booking statuses use `CHECK` constraints instead of `ENUM` types, so the allowed values are easy to change later.
- A booking keeps its `total_price` as it was at booking time (tickets x price on that day). A later change to an event's price does not change old bookings.
- `available_seats` always stays between 0 and `total_seats`.
- A confirmed booking reduces the available seats. A booking is rejected when there are too few seats.
- Cancelling a booking gives its seats back and keeps the record. Cancelled bookings are excluded from ticket sales and revenue.
- An organizer cannot book tickets for their own event, but can book other organizers' events.
- Passwords are stored as hashes, never as plain text.
- Every table has `created_at` and `updated_at` timestamps that fill in automatically. `updated_at` is refreshed by a trigger on every update.
- Money is stored as `NUMERIC(10,2)` (two decimal places). Event time is `TIMESTAMPTZ`.
- SQL keywords are written in UPPERCASE and every table has a short alias to keep the queries readable.

## Database Tables

### Users Table

Stores the people who use the platform.

Attributes:

- `id` (Primary Key, auto-generated)
- `name` (required)
- `email` (Unique, required)
- `password` (required, hashed)
- `role` (`attendee` or `organizer`, default `attendee`)
- `created_at`, `updated_at`

### Events Table

Stores the events that organizers run.

Attributes:

- `id` (Primary Key, auto-generated)
- `title` (required, not unique because two events can share a title)
- `description` (required)
- `category` (required)
- `date` (required, date and time of the event)
- `location` (required)
- `total_seats` (greater than 0)
- `available_seats` (between 0 and `total_seats`)
- `price` (0 or more, two decimal places)
- `organizer_id` (Foreign Key referencing Users)
- `created_at`, `updated_at`

### Bookings Table

Stores every time a user books tickets for an event. It links users and events.

Attributes:

- `id` (Primary Key, auto-generated)
- `event_id` (Foreign Key referencing Events)
- `attendee_id` (Foreign Key referencing Users)
- `tickets_booked` (1 or more)
- `total_price` (0 or more, fixed at booking time)
- `status` (`confirmed` or `cancelled`, default `confirmed`)
- `created_at`, `updated_at`

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
| --- | --- | --- | --- |
| User → Events | 1:N | N:1 | A user (organizer) can run zero or more events. Each event has one organizer. |
| User → Bookings | 1:N | N:1 | A user can make zero or more bookings. Each booking belongs to one user. |
| Event → Bookings | 1:N | N:1 | An event can receive zero or more bookings. Each booking is for one event. |
| Users ↔ Events | M:N | M:N | A user can attend many events and an event can have many attendees. The `bookings` table sits in the middle and holds the extra data such as tickets, price and status. The organizer relationship is separate. |

## ERD

[EventHive ERD](https://drive.google.com/file/d/1iqVThPy1zkzmja2QoJuBJIVBSVhTDGMR/view)

## queries.sql Explanation

All four queries are written in the `queries.sql` file, in order, and each one is labelled with a comment.

### Query 1: INNER JOIN

Requirement:
Show every booking with the attendee's name and the event's title, ordered by booking ID.

Explanation:
The `bookings` table is joined to `users` through `attendee_id` and to `events` through `event_id`, both with `INNER JOIN`.
Every booking has a valid user and a valid event because of the foreign keys, so no booking is lost.
Confirmed and cancelled bookings both appear, and `ORDER BY` booking ID gives the required order.

### Query 2: NOT EXISTS

Requirement:
Find events that have never received a booking.

Explanation:
For each event, the inner `SELECT` looks for any row in `bookings` that points to it.
`NOT EXISTS` keeps the event only when that search finds nothing.
An event whose bookings were all cancelled still has booking history, so it is not listed.

### Query 3: WHERE

Requirement:
List tech events that still have seats and start on or after 2027-02-01 09:00 in Dhaka.

Explanation:
Three conditions are joined with `AND`: the category is `tech`, `available_seats` is above zero, and the event date is on or after `2027-02-01 09:00:00+06` (that exact time is included).
A sold-out event is filtered out.
The result is sorted by start time, then by event ID.

### Query 4: GROUP BY and HAVING

Requirement:
Find events with more than two confirmed bookings and show their confirmed bookings, tickets sold and revenue.

Explanation:
`WHERE` removes cancelled bookings before the grouping happens, because `WHERE` filters rows.
`GROUP BY` event ID makes one group per event, which keeps two events with the same title separate.
`HAVING` then removes groups with two or fewer confirmed bookings, because `HAVING` filters groups after `COUNT` and `SUM` are calculated.
The result is sorted by revenue (highest first), then by event ID.

## How to run

Create a fresh PostgreSQL database, create the three tables as shown in the ERD above, load the official sample data from the assignment, and then run the four queries:

```bash
psql -d eventhive -f queries.sql
```

`queries.sql` (in this repository) contains the four queries, in order, each labelled with a comment.

## Key Features

- Clean three-table design with proper keys and constraints
- Price snapshot stored at booking time
- Seat availability handled by triggers (reserve on booking, restore on cancel)
- Use of `INNER JOIN`, `NOT EXISTS`, `WHERE`, `GROUP BY`, `HAVING`, `COUNT` and `SUM`
- Queries tested in PostgreSQL against the official sample dataset (5 users, 7 events, 15 bookings)

## Viva Video

[(https://drive.google.com/drive/folders/1qbXwiUMUhnItfau2xgd5tz1QHphpZY3b)]

## Conclusion

EventHive shows how a simple event booking platform can be modelled with three related tables and queried with joins, existence checks, filters and grouped reports.
