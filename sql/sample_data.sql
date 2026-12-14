-- Synthetic data only. Load once into an empty schema.

BEGIN;

INSERT INTO dim_date (date_key, full_date, day_of_week, month, quarter, year, is_weekend) VALUES
(20260101, '2026-01-01', 4, 1, 1, 2026, FALSE),
(20260102, '2026-01-02', 5, 1, 1, 2026, FALSE),
(20260103, '2026-01-03', 6, 1, 1, 2026, TRUE);

INSERT INTO dim_page (page_key, page_url, page_type, site_section, page_title) VALUES
(1, '/', 'homepage', 'general', 'Home'),
(2, '/news/climate', 'article', 'news', 'Climate news'),
(3, '/subscribe', 'subscription', 'membership', 'Subscribe'),
(4, '/culture/books', 'article', 'culture', 'Book reviews');

INSERT INTO dim_traffic_source (traffic_source_key, traffic_source, medium, utm_campaign, channel_group) VALUES
(1, 'google', 'organic', NULL, 'Organic Search'),
(2, 'facebook', 'social', 'winter-reading', 'Social'),
(3, 'direct', 'none', NULL, 'Direct');

INSERT INTO dim_user (user_key, user_id, user_cohort, signup_date, country, user_type) VALUES
(0, 0, 'unknown', NULL, 'Unknown', 'anonymous'),
(1, 101, '2025-Q4', '2025-10-15', 'IN', 'registered'),
(2, 102, '2025-Q4', '2025-11-01', 'US', 'registered'),
(3, 103, '2026-Q1', '2026-01-01', 'GB', 'registered');

INSERT INTO dim_device (device_key, device_type, browser, operating_system) VALUES
(1, 'desktop', 'Chrome', 'Windows'),
(2, 'mobile', 'Safari', 'iOS');

INSERT INTO fact_sessions (session_fact_key, date_key, landing_page_key, traffic_source_key, user_key, device_key, session_id, pageview_count, session_duration_seconds, is_bounce, has_conversion) VALUES
(1, 20260101, 1, 1, 1, 1, 101, 3, 180, FALSE, TRUE),
(2, 20260101, 2, 1, 2, 2, 102, 1, 20, TRUE, FALSE),
(3, 20260101, 4, 2, 3, 2, 103, 2, 90, FALSE, FALSE),
(4, 20260102, 1, 3, 0, 2, 104, 1, 0, TRUE, FALSE),
(5, 20260102, 4, 2, 2, 1, 105, 3, 210, FALSE, TRUE),
(6, 20260102, 2, 1, 1, 1, 106, 2, 120, FALSE, FALSE);

INSERT INTO fact_pageviews (pageview_fact_key, date_key, page_key, traffic_source_key, user_key, device_key, pageview_id, session_id, time_on_page_seconds, click_count, page_sequence, is_landing_page, is_exit_page, is_bounce) VALUES
(1, 20260101, 1, 1, 1, 1, 10001, 101, 30, 1, 1, TRUE, FALSE, FALSE),
(2, 20260101, 2, 1, 1, 1, 10002, 101, 100, 2, 2, FALSE, FALSE, FALSE),
(3, 20260101, 3, 1, 1, 1, 10003, 101, 50, 1, 3, FALSE, TRUE, FALSE),
(4, 20260101, 2, 1, 2, 2, 10004, 102, 20, 0, 1, TRUE, TRUE, TRUE),
(5, 20260101, 4, 2, 3, 2, 10005, 103, 60, 2, 1, TRUE, FALSE, FALSE),
(6, 20260101, 2, 2, 3, 2, 10006, 103, 30, 1, 2, FALSE, TRUE, FALSE),
(7, 20260102, 1, 3, 0, 2, 10007, 104, 0, 0, 1, TRUE, TRUE, TRUE),
(8, 20260102, 4, 2, 2, 1, 10008, 105, 80, 2, 1, TRUE, FALSE, FALSE),
(9, 20260102, 1, 2, 2, 1, 10009, 105, 50, 1, 2, FALSE, FALSE, FALSE),
(10, 20260102, 3, 2, 2, 1, 10010, 105, 80, 2, 3, FALSE, TRUE, FALSE),
(11, 20260102, 2, 1, 1, 1, 10011, 106, 60, 1, 1, TRUE, FALSE, FALSE),
(12, 20260103, 4, 1, 1, 1, 10012, 106, 60, 1, 2, FALSE, TRUE, FALSE);

COMMIT;
