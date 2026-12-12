
-- ============================================
-- BOOKMYSHOW TICKETING DATABASE
-- MySQL 8.0+
-- ============================================

CREATE DATABASE IF NOT EXISTS bookmyshow_design;
USE bookmyshow_design;

-- 1. CITIES
CREATE TABLE cities (
    city_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    city_name VARCHAR(100) NOT NULL,
    state_name VARCHAR(100) NOT NULL,
    country_code CHAR(2) NOT NULL,
    UNIQUE (city_name, state_name, country_code)
) ENGINE=InnoDB;

-- 2. THEATRES
CREATE TABLE theatres (
    theatre_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    city_id BIGINT UNSIGNED NOT NULL,
    theatre_name VARCHAR(160) NOT NULL,
    address_line VARCHAR(255) NOT NULL,
    postal_code VARCHAR(20),
    timezone_name VARCHAR(64) DEFAULT 'Asia/Kolkata',
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (city_id) REFERENCES cities(city_id),
    INDEX idx_theatre_city (city_id, is_active)
) ENGINE=InnoDB;

-- 3. SCREENS
CREATE TABLE screens (
    screen_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    theatre_id BIGINT UNSIGNED NOT NULL,
    screen_name VARCHAR(80) NOT NULL,
    capacity SMALLINT UNSIGNED NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (theatre_id) REFERENCES theatres(theatre_id),
    UNIQUE (theatre_id, screen_name),
    CHECK (capacity > 0)
) ENGINE=InnoDB;

-- 4. SEAT CATEGORIES
CREATE TABLE seat_categories (
    seat_category_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(40) NOT NULL UNIQUE,
    description VARCHAR(255)
) ENGINE=InnoDB;

-- 5. SEATS
CREATE TABLE seats (
    seat_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    screen_id BIGINT UNSIGNED NOT NULL,
    seat_category_id SMALLINT UNSIGNED NOT NULL,
    row_label VARCHAR(5) NOT NULL,
    seat_number SMALLINT UNSIGNED NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (screen_id) REFERENCES screens(screen_id),
    FOREIGN KEY (seat_category_id)
        REFERENCES seat_categories(seat_category_id),
    UNIQUE (screen_id, row_label, seat_number),
    CHECK (seat_number > 0)
) ENGINE=InnoDB;

-- 6. MOVIES
CREATE TABLE movies (
    movie_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    duration_minutes SMALLINT UNSIGNED NOT NULL,
    certificate VARCHAR(10),
    release_date DATE,
    synopsis TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    CHECK (duration_minutes > 0),
    INDEX idx_movie_title (title)
) ENGINE=InnoDB;

-- 7. LANGUAGES
CREATE TABLE languages (
    language_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    language_name VARCHAR(60) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 8. MOVIE LANGUAGES
CREATE TABLE movie_languages (
    movie_id BIGINT UNSIGNED NOT NULL,
    language_id SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (movie_id, language_id),
    FOREIGN KEY (movie_id) REFERENCES movies(movie_id),
    FOREIGN KEY (language_id) REFERENCES languages(language_id)
) ENGINE=InnoDB;

-- 9. GENRES
CREATE TABLE genres (
    genre_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    genre_name VARCHAR(60) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 10. MOVIE GENRES
CREATE TABLE movie_genres (
    movie_id BIGINT UNSIGNED NOT NULL,
    genre_id SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (movie_id, genre_id),
    FOREIGN KEY (movie_id) REFERENCES movies(movie_id),
    FOREIGN KEY (genre_id) REFERENCES genres(genre_id)
) ENGINE=InnoDB;

-- 11. SHOWS
CREATE TABLE shows (
    show_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    screen_id BIGINT UNSIGNED NOT NULL,
    movie_id BIGINT UNSIGNED NOT NULL,
    starts_at DATETIME NOT NULL,
    ends_at DATETIME NOT NULL,
    format_name VARCHAR(30) DEFAULT '2D',
    show_status ENUM(
        'SCHEDULED',
        'CANCELLED',
        'COMPLETED'
    ) DEFAULT 'SCHEDULED',
    FOREIGN KEY (screen_id) REFERENCES screens(screen_id),
    FOREIGN KEY (movie_id) REFERENCES movies(movie_id),
    UNIQUE (screen_id, starts_at),
    CHECK (ends_at > starts_at),
    INDEX idx_show_screen_start (
        screen_id, starts_at, show_status
    ),
    INDEX idx_show_start (starts_at, show_status)
) ENGINE=InnoDB;

-- 12. USERS
CREATE TABLE app_users (
    user_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(254) NOT NULL UNIQUE,
    phone_e164 VARCHAR(20) UNIQUE,
    created_at DATETIME(6) DEFAULT CURRENT_TIMESTAMP(6)
) ENGINE=InnoDB;

-- 13. SHOW SEATS
-- Each show has its own inventory for every physical seat.
CREATE TABLE show_seats (
    show_id BIGINT UNSIGNED NOT NULL,
    seat_id BIGINT UNSIGNED NOT NULL,
    price DECIMAL(10,2) NOT NULL,

    seat_status ENUM(
        'AVAILABLE',
        'HELD',
        'BOOKED',
        'BLOCKED'
    ) DEFAULT 'AVAILABLE',

    hold_token CHAR(36),
    hold_expires_at DATETIME(6),
    held_by_user_id BIGINT UNSIGNED,
    version BIGINT UNSIGNED DEFAULT 0,

    updated_at DATETIME(6)
        DEFAULT CURRENT_TIMESTAMP(6)
        ON UPDATE CURRENT_TIMESTAMP(6),

    PRIMARY KEY (show_id, seat_id),

    FOREIGN KEY (show_id) REFERENCES shows(show_id),
    FOREIGN KEY (seat_id) REFERENCES seats(seat_id),
    FOREIGN KEY (held_by_user_id)
        REFERENCES app_users(user_id),

    CHECK (price >= 0),

    INDEX idx_expired_holds (
        seat_status, hold_expires_at
    )
) ENGINE=InnoDB;

-- 14. BOOKINGS
CREATE TABLE bookings (
    booking_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    booking_reference VARCHAR(32) NOT NULL UNIQUE,
    user_id BIGINT UNSIGNED NOT NULL,
    show_id BIGINT UNSIGNED NOT NULL,

    booking_status ENUM(
        'PENDING',
        'CONFIRMED',
        'EXPIRED',
        'CANCELLED',
        'FAILED'
    ) DEFAULT 'PENDING',

    total_amount DECIMAL(12,2) NOT NULL,
    currency CHAR(3) DEFAULT 'INR',
    idempotency_key VARCHAR(100) NOT NULL,

    created_at DATETIME(6) DEFAULT CURRENT_TIMESTAMP(6),
    expires_at DATETIME(6),
    confirmed_at DATETIME(6),

    FOREIGN KEY (user_id) REFERENCES app_users(user_id),
    FOREIGN KEY (show_id) REFERENCES shows(show_id),

    UNIQUE (user_id, idempotency_key),

    INDEX idx_booking_user (user_id, created_at),
    INDEX idx_booking_expiry (booking_status, expires_at),

    CHECK (total_amount >= 0)
) ENGINE=InnoDB;

-- 15. BOOKING SEATS
CREATE TABLE booking_seats (
    booking_id BIGINT UNSIGNED NOT NULL,
    show_id BIGINT UNSIGNED NOT NULL,
    seat_id BIGINT UNSIGNED NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,

    PRIMARY KEY (booking_id, seat_id),

    -- Prevents the same seat being sold twice for one show.
    UNIQUE (show_id, seat_id),

    FOREIGN KEY (booking_id)
        REFERENCES bookings(booking_id),

    FOREIGN KEY (show_id, seat_id)
        REFERENCES show_seats(show_id, seat_id),

    CHECK (unit_price >= 0)
) ENGINE=InnoDB;

-- 16. PAYMENTS
CREATE TABLE payments (
    payment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    booking_id BIGINT UNSIGNED NOT NULL,
    provider VARCHAR(40) NOT NULL,
    provider_payment_id VARCHAR(120),
    amount DECIMAL(12,2) NOT NULL,
    currency CHAR(3) DEFAULT 'INR',

    payment_status ENUM(
        'INITIATED',
        'AUTHORIZED',
        'CAPTURED',
        'FAILED',
        'REFUNDED'
    ) DEFAULT 'INITIATED',

    created_at DATETIME(6) DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6)
        DEFAULT CURRENT_TIMESTAMP(6)
        ON UPDATE CURRENT_TIMESTAMP(6),

    FOREIGN KEY (booking_id)
        REFERENCES bookings(booking_id),

    UNIQUE (provider, provider_payment_id),
    INDEX idx_payment_booking (booking_id, payment_status),

    CHECK (amount >= 0)
) ENGINE=InnoDB;

-- 17. PAYMENT WEBHOOK EVENTS
CREATE TABLE payment_webhook_events (
    webhook_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    provider VARCHAR(40) NOT NULL,
    provider_event_id VARCHAR(160) NOT NULL,
    event_type VARCHAR(80) NOT NULL,
    payload JSON NOT NULL,

    processing_status ENUM(
        'RECEIVED',
        'PROCESSING',
        'PROCESSED',
        'FAILED'
    ) DEFAULT 'RECEIVED',

    received_at DATETIME(6) DEFAULT CURRENT_TIMESTAMP(6),
    processed_at DATETIME(6),
    error_message VARCHAR(500),

    UNIQUE (provider, provider_event_id),
    INDEX idx_webhook_status (
        processing_status, received_at
    )
) ENGINE=InnoDB;


-- ============================================
-- SAMPLE DATA
-- ============================================

INSERT INTO cities
(city_name, state_name, country_code)
VALUES
('Hyderabad', 'Telangana', 'IN');

INSERT INTO theatres
(city_id, theatre_name, address_line, postal_code)
VALUES
(1, 'PVR Central Mall', 'Central Mall, Hyderabad', '500001');

INSERT INTO screens
(theatre_id, screen_name, capacity)
VALUES
(1, 'Screen 1', 4);

INSERT INTO seat_categories
(category_name, description)
VALUES
('CLASSIC', 'Standard seat'),
('PREMIUM', 'Premium seat');

INSERT INTO seats
(screen_id, seat_category_id, row_label, seat_number)
VALUES
(1, 1, 'A', 1),
(1, 1, 'A', 2),
(1, 2, 'B', 1),
(1, 2, 'B', 2);

INSERT INTO movies
(title, duration_minutes, certificate, release_date, synopsis)
VALUES
('The Example Adventure', 140, 'UA',
 '2026-12-01', 'Fictional sample movie');

INSERT INTO languages (language_name)
VALUES ('English');

INSERT INTO movie_languages
(movie_id, language_id)
VALUES (1, 1);

INSERT INTO genres (genre_name)
VALUES ('Adventure');

INSERT INTO movie_genres
(movie_id, genre_id)
VALUES (1, 1);

INSERT INTO shows
(screen_id, movie_id, starts_at, ends_at, format_name)
VALUES
(1, 1, '2026-12-13 10:00:00',
 '2026-12-13 12:20:00', '2D'),

(1, 1, '2026-12-13 14:00:00',
 '2026-12-13 16:20:00', '2D');

INSERT INTO app_users
(full_name, email, phone_e164)
VALUES
('Aarav Mehta', 'aarav@example.com',
 '+919900000001');

-- Generate inventory for every seat in each sample show.
INSERT INTO show_seats (show_id, seat_id, price)
SELECT
    sh.show_id,
    s.seat_id,
    CASE
        WHEN s.seat_category_id = 2 THEN 350.00
        ELSE 220.00
    END
FROM shows sh
JOIN screens sc
    ON sc.screen_id = sh.screen_id
JOIN seats s
    ON s.screen_id = sc.screen_id
WHERE sh.show_id IN (1, 2)
  AND s.is_active = TRUE;

-- Verify sample records.
SELECT * FROM cities;
SELECT * FROM theatres;
SELECT * FROM screens;
SELECT * FROM seats;
SELECT * FROM movies;
SELECT * FROM shows;
SELECT * FROM show_seats;
