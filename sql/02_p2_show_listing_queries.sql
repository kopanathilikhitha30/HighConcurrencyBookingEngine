
-- ============================================
-- P2: SHOWS BY THEATRE AND DATE
-- ============================================

USE bookmyshow_design;

-- Input parameters
SET @theatre_id = 1;
SET @show_date = '2026-12-13';

-- Get all shows at the selected theatre
-- on the selected date.

SELECT
    sh.show_id,
    m.title AS movie_name,
    sc.screen_name,
    DATE(sh.starts_at) AS show_date,
    TIME(sh.starts_at) AS start_time,
    TIME(sh.ends_at) AS end_time,
    sh.format_name

FROM shows sh

INNER JOIN screens sc
    ON sh.screen_id = sc.screen_id

INNER JOIN theatres th
    ON sc.theatre_id = th.theatre_id

INNER JOIN movies m
    ON sh.movie_id = m.movie_id

WHERE th.theatre_id = @theatre_id

AND sh.starts_at >= @show_date

AND sh.starts_at < DATE_ADD(
    @show_date,
    INTERVAL 1 DAY
)

AND sh.show_status = 'SCHEDULED'

ORDER BY
    sh.starts_at,
    sc.screen_name;


-- ============================================
-- OPTIONAL: NEXT 7 DAYS OF SHOWS
-- ============================================

SET @from_date = '2026-12-13';

SELECT
    DATE(sh.starts_at) AS show_date,
    m.title AS movie_name,
    sc.screen_name,
    TIME(sh.starts_at) AS start_time,
    TIME(sh.ends_at) AS end_time,
    sh.format_name

FROM shows sh

INNER JOIN screens sc
    ON sh.screen_id = sc.screen_id

INNER JOIN movies m
    ON sh.movie_id = m.movie_id

WHERE sc.theatre_id = @theatre_id

AND sh.starts_at >= @from_date

AND sh.starts_at < DATE_ADD(
    @from_date,
    INTERVAL 7 DAY
)

AND sh.show_status = 'SCHEDULED'

ORDER BY
    sh.starts_at,
    sc.screen_name;
