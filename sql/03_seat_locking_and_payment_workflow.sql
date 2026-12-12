
-- ============================================
-- BOOKMYSHOW SEAT LOCKING AND PAYMENT WORKFLOW
-- MySQL 8.0+
-- ============================================

USE bookmyshow_design;


-- ============================================
-- 1. CHECK AND LOCK SELECTED SEATS
-- ============================================

-- Application starts a transaction.
START TRANSACTION;

-- Example: customer requests seats 1 and 2
-- for show 1.

SELECT
    show_id,
    seat_id,
    seat_status,
    hold_expires_at

FROM show_seats

WHERE show_id = 1

AND seat_id IN (1, 2)

AND (
    seat_status = 'AVAILABLE'

    OR (
        seat_status = 'HELD'
        AND hold_expires_at <= UTC_TIMESTAMP(6)
    )
)

ORDER BY seat_id

FOR UPDATE;

-- IMPORTANT:
-- Application must check that exactly two rows
-- were returned.
--
-- If fewer than two rows are returned:
-- ROLLBACK;
--
-- Otherwise continue.


-- ============================================
-- 2. HOLD SEATS FOR FIVE MINUTES
-- ============================================

-- Generate one unique UUID hold token
-- in the application.

SET @hold_token = UUID();

UPDATE show_seats

SET
    seat_status = 'HELD',

    hold_token = @hold_token,

    held_by_user_id = 1,

    hold_expires_at =
        UTC_TIMESTAMP(6) + INTERVAL 5 MINUTE,

    version = version + 1

WHERE show_id = 1

AND seat_id IN (1, 2)

AND (
    seat_status = 'AVAILABLE'

    OR (
        seat_status = 'HELD'
        AND hold_expires_at <= UTC_TIMESTAMP(6)
    )
);

-- Application must verify ROW_COUNT() = 2.
-- Insert the PENDING booking and its booking_seats
-- records in this same transaction.
--
-- COMMIT only after all operations succeed.
-- Otherwise ROLLBACK.


-- ============================================
-- 3. CHECK HELD SEATS
-- ============================================

SELECT
    show_id,
    seat_id,
    seat_status,
    hold_expires_at,
    held_by_user_id

FROM show_seats

WHERE show_id = 1

ORDER BY seat_id;


-- ============================================
-- 4. FIND EXPIRED SEAT HOLDS
-- ============================================

SELECT
    show_id,
    seat_id,
    hold_token,
    hold_expires_at

FROM show_seats

WHERE seat_status = 'HELD'

AND hold_expires_at <= UTC_TIMESTAMP(6)

ORDER BY hold_expires_at

LIMIT 100;


-- ============================================
-- 5. RELEASE EXPIRED SEATS
-- ============================================

-- Run inside a transaction.
-- Lock and recheck each selected row first.

START TRANSACTION;

SELECT
    show_id,
    seat_id,
    hold_token

FROM show_seats

WHERE seat_status = 'HELD'

AND hold_expires_at <= UTC_TIMESTAMP(6)

ORDER BY hold_expires_at

LIMIT 100

FOR UPDATE SKIP LOCKED;

-- After selecting the rows, the expiry worker:
-- 1. Rechecks that each hold is still expired.
-- 2. Updates only those exact selected rows.
-- 3. Clears the matching hold token and user.
-- 4. Marks the associated PENDING booking EXPIRED
--    if no other active hold remains for that booking.
-- 5. Commits the transaction.

-- Example for a specific expired seat:
UPDATE show_seats

SET
    seat_status = 'AVAILABLE',
    hold_token = NULL,
    hold_expires_at = NULL,
    held_by_user_id = NULL,
    version = version + 1

WHERE show_id = 1
AND seat_id = 1
AND seat_status = 'HELD'
AND hold_expires_at <= UTC_TIMESTAMP(6);

-- COMMIT after the associated booking state
-- has also been updated.


-- ============================================
-- 6. PREVENT DOUBLE BOOKING
-- ============================================

-- The booking_seats table already has:
--
-- UNIQUE (show_id, seat_id)
--
-- This prevents the same seat for the same show
-- from being inserted into two bookings.
--
-- Example booking insert (illustrative):
--
-- INSERT INTO booking_seats
-- (booking_id, show_id, seat_id, unit_price)
-- VALUES (1, 1, 1, 220.00);
--
-- A second booking for show 1, seat 1
-- will fail with a duplicate-key error.


-- ============================================
-- 7. PAYMENT WEBHOOK IDEMPOTENCY
-- ============================================

-- Payment provider sends a webhook.
-- First insert the event into the webhook inbox.

INSERT INTO payment_webhook_events
(
    provider,
    provider_event_id,
    event_type,
    payload
)

VALUES
(
    'RAZORPAY',
    'evt_sample_001',
    'payment.captured',
    JSON_OBJECT(
        'payment_id', 'pay_sample_001',
        'amount', 44000,
        'currency', 'INR'
    )
);

-- UNIQUE(provider, provider_event_id)
-- prevents duplicate event insertion.
--
-- If the same event is delivered again,
-- handle the duplicate-key response by
-- acknowledging it without repeating side effects.


-- ============================================
-- 8. PAYMENT RECORD
-- ============================================

INSERT INTO payments
(
    booking_id,
    provider,
    provider_payment_id,
    amount,
    currency,
    payment_status
)

VALUES
(
    1,
    'RAZORPAY',
    'pay_sample_001',
    440.00,
    'INR',
    'CAPTURED'
);


-- ============================================
-- 9. CONFIRM BOOKING
-- ============================================

-- Application must first verify:
-- 1. Provider webhook signature.
-- 2. Payment amount and currency.
-- 3. Booking is still PENDING.
-- 4. Hold token matches.
-- 5. Hold has not expired.
--
-- Then execute the following state changes
-- together in one database transaction.

START TRANSACTION;

-- Lock the booking.
SELECT *
FROM bookings
WHERE booking_id = 1
FOR UPDATE;

-- Lock the relevant seats.
SELECT *
FROM show_seats
WHERE show_id = 1
AND seat_id IN (1, 2)
ORDER BY seat_id
FOR UPDATE;

-- Verify hold ownership and expiry in application.
-- Do not continue if either check fails.

UPDATE show_seats

SET
    seat_status = 'BOOKED',
    hold_token = NULL,
    hold_expires_at = NULL,
    held_by_user_id = NULL,
    version = version + 1

WHERE show_id = 1
AND seat_id IN (1, 2)
AND seat_status = 'HELD'
AND hold_token = @hold_token
AND hold_expires_at > UTC_TIMESTAMP(6);

-- Application must verify that both seats changed.

UPDATE bookings

SET
    booking_status = 'CONFIRMED',
    confirmed_at = UTC_TIMESTAMP(6)

WHERE booking_id = 1
AND booking_status = 'PENDING';

-- Mark the corresponding payment webhook
-- as PROCESSED in this transaction.

-- COMMIT only if all validations and updates succeed.
-- Otherwise ROLLBACK.


-- ============================================
-- 10. CHECK FINAL BOOKING STATUS
-- ============================================

SELECT
    b.booking_reference,
    b.booking_status,
    b.total_amount,
    p.payment_status

FROM bookings b

LEFT JOIN payments p
    ON b.booking_id = p.booking_id

WHERE b.booking_id = 1;
