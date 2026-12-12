\# High Concurrency Booking Engine



\## Overview

A database design project for a high-concurrency movie ticket booking system inspired by BookMyShow.



\## Project Structure



```text

HighConcurrencyBookingEngine/

├── docs/

│   └── HighConcurruencyBookingEngine.pdf

└── sql/

&#x20;   ├── 01\_schema\_and\_sample\_data.sql

&#x20;   ├── 02\_p2\_show\_listing\_queries.sql

&#x20;   └── 03\_seat\_locking\_and\_payment\_workflow.sql

```



\## Features

\- Normalized relational database schema.

\- Sample data for theatres, screens, movies, shows and seats.

\- Theatre-wise show listing queries.

\- Seat locking and timed reservation workflow.

\- Booking and payment workflow examples.

\- Documentation covering high-concurrency booking design.



\## Technology

\- MySQL 8.0+

\- SQL

\- Redis-based seat-locking design



\## Execution Order

1\. Run `sql/01\_schema\_and\_sample\_data.sql`.

2\. Run `sql/02\_p2\_show\_listing\_queries.sql`.

3\. Refer to `sql/03\_seat\_locking\_and\_payment\_workflow.sql` for the booking workflow.



\*\*Note:\*\* The third SQL file illustrates the workflow and requires application-level orchestration for a complete implementation.

