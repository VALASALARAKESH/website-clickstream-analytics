-- Each query returns zero rows on valid, finalized example data.
-- Q1 duplicate source pageview IDs
SELECT pageview_id FROM fact_pageviews GROUP BY pageview_id HAVING COUNT(*)>1;
-- Q2 duplicate session IDs
SELECT session_id FROM fact_sessions GROUP BY session_id HAVING COUNT(*)>1;
-- Q3 duplicate sequence within session
SELECT session_id,page_sequence FROM fact_pageviews GROUP BY session_id,page_sequence HAVING COUNT(*)>1;
-- Q4 invalid pageview measures
SELECT pageview_id FROM fact_pageviews WHERE time_on_page_seconds<0 OR click_count<0 OR page_sequence<1;
-- Q5 invalid session measures or bounce flag
SELECT session_id FROM fact_sessions WHERE pageview_count<1 OR session_duration_seconds<0 OR is_bounce<>(pageview_count=1);
-- Q6 missing session summary
SELECT p.pageview_id FROM fact_pageviews p LEFT JOIN fact_sessions s ON s.session_id=p.session_id WHERE s.session_id IS NULL;
-- Q7 session count reconciliation
SELECT s.session_id FROM fact_sessions s LEFT JOIN fact_pageviews p ON p.session_id=s.session_id
GROUP BY s.session_id,s.pageview_count HAVING COUNT(p.pageview_fact_key)<>s.pageview_count;
-- Q8 exactly one landing and exit and contiguous sequence
SELECT session_id FROM fact_pageviews GROUP BY session_id HAVING
 SUM(CASE WHEN is_landing_page THEN 1 ELSE 0 END)<>1 OR SUM(CASE WHEN is_exit_page THEN 1 ELSE 0 END)<>1
 OR MIN(page_sequence)<>1 OR MAX(page_sequence)<>COUNT(*);
-- Q9 landing page, start date and landing position agreement (demo policy)
SELECT p.pageview_id FROM fact_pageviews p JOIN fact_sessions s ON p.session_id=s.session_id
WHERE p.is_landing_page<>(p.page_sequence=1) OR (p.is_landing_page AND (p.page_key<>s.landing_page_key OR p.date_key<>s.date_key));
-- Q10 exit position, bounce and session-level attributes agree (demo fixed-at-entry policy)
SELECT p.pageview_id FROM fact_pageviews p JOIN fact_sessions s ON p.session_id=s.session_id
WHERE p.is_exit_page<>(p.page_sequence=s.pageview_count) OR p.is_bounce<>s.is_bounce
 OR p.traffic_source_key<>s.traffic_source_key OR p.user_key<>s.user_key OR p.device_key<>s.device_key;
