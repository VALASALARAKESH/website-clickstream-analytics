-- Q1: Daily pageview activity (event date, not session start date).
SELECT d.full_date, COUNT(*) AS pageviews, SUM(p.click_count) AS clicks,
       AVG(1.0 * p.time_on_page_seconds) AS avg_seconds_on_page
FROM fact_pageviews p JOIN dim_date d ON d.date_key=p.date_key
GROUP BY d.full_date ORDER BY d.full_date;

-- Q2: Bounce and conversion rate by session acquisition source.
SELECT t.traffic_source, t.medium, COUNT(*) AS sessions,
       SUM(CASE WHEN s.is_bounce THEN 1 ELSE 0 END) AS bounced_sessions,
       ROUND(100.0*SUM(CASE WHEN s.is_bounce THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) AS bounce_pct,
       SUM(CASE WHEN s.has_conversion THEN 1 ELSE 0 END) AS converted_sessions,
       ROUND(100.0*SUM(CASE WHEN s.has_conversion THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) AS conversion_pct
FROM fact_sessions s JOIN dim_traffic_source t ON t.traffic_source_key=s.traffic_source_key
GROUP BY t.traffic_source,t.medium ORDER BY sessions DESC,t.traffic_source;

-- Q3: Landing-page performance by acquisition channel.
SELECT p.page_url, t.channel_group, COUNT(*) AS sessions,
       ROUND(100.0*SUM(CASE WHEN s.is_bounce THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) AS bounce_pct,
       ROUND(100.0*SUM(CASE WHEN s.has_conversion THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) AS conversion_pct
FROM fact_sessions s JOIN dim_page p ON p.page_key=s.landing_page_key
JOIN dim_traffic_source t ON t.traffic_source_key=s.traffic_source_key
GROUP BY p.page_url,t.channel_group ORDER BY sessions DESC,p.page_url,t.channel_group;

-- Q4: Ordered pages in converting sessions (not proven pre-conversion).
SELECT s.session_id,p.page_sequence,d.page_url,p.time_on_page_seconds
FROM fact_sessions s JOIN fact_pageviews p ON p.session_id=s.session_id
JOIN dim_page d ON d.page_key=p.page_key
WHERE s.has_conversion ORDER BY s.session_id,p.page_sequence;

-- Q5: Campaign performance, including unattributed sessions.
SELECT COALESCE(t.utm_campaign,'(none)') AS campaign, COUNT(*) AS sessions,
       SUM(CASE WHEN s.has_conversion THEN 1 ELSE 0 END) AS converted_sessions
FROM fact_sessions s JOIN dim_traffic_source t ON t.traffic_source_key=s.traffic_source_key
GROUP BY COALESCE(t.utm_campaign,'(none)') ORDER BY campaign;

-- Q6: Device engagement, at session grain.
SELECT d.device_type,d.browser,COUNT(*) AS sessions,
       AVG(1.0*s.session_duration_seconds) AS avg_session_seconds,
       AVG(1.0*s.pageview_count) AS pages_per_session
FROM fact_sessions s JOIN dim_device d ON d.device_key=s.device_key
GROUP BY d.device_type,d.browser ORDER BY d.device_type,d.browser;

-- Q7: Known-user conversion rate by cohort (whole selected period).
-- Anonymous sentinel excluded; cannot deduplicate distinct anonymous visitors.
WITH users AS (
 SELECT u.user_id,u.user_cohort,MAX(CASE WHEN s.has_conversion THEN 1 ELSE 0 END) AS converted
 FROM fact_sessions s JOIN dim_user u ON u.user_key=s.user_key
 WHERE u.user_type <> 'anonymous' AND u.user_id <> 0
 GROUP BY u.user_id,u.user_cohort
)
SELECT user_cohort,COUNT(*) AS known_visitors,SUM(converted) AS converted_visitors,
 ROUND(100.0*SUM(converted)/NULLIF(COUNT(*),0),2) AS visitor_conversion_pct
FROM users GROUP BY user_cohort ORDER BY user_cohort;

-- Q8: Overall KPIs; aggregate facts separately to avoid fanout.
WITH sessions AS (
 SELECT COUNT(*) AS sessions,SUM(CASE WHEN is_bounce THEN 1 ELSE 0 END) AS bounced,
 SUM(CASE WHEN has_conversion THEN 1 ELSE 0 END) AS converted FROM fact_sessions
), views AS (SELECT COUNT(*) AS pageviews,SUM(click_count) AS clicks FROM fact_pageviews)
SELECT sessions,pageviews,clicks,bounced,converted,
 ROUND(100.0*bounced/NULLIF(sessions,0),2) AS bounce_pct,
 ROUND(100.0*converted/NULLIF(sessions,0),2) AS conversion_pct,
 ROUND(1.0*pageviews/NULLIF(sessions,0),2) AS pages_per_session
FROM sessions CROSS JOIN views;

-- Q9: Daily session-start cohort KPIs, including later pageviews in that session.
SELECT d.full_date,COUNT(*) AS sessions,SUM(s.pageview_count) AS session_cohort_pageviews,
 SUM(CASE WHEN s.is_bounce THEN 1 ELSE 0 END) AS bounced_sessions,
 SUM(CASE WHEN s.has_conversion THEN 1 ELSE 0 END) AS converted_sessions
FROM fact_sessions s JOIN dim_date d ON d.date_key=s.date_key
GROUP BY d.full_date ORDER BY d.full_date;

-- Q10: Page popularity and exit share (not session bounce rate).
SELECT d.page_url,COUNT(*) AS pageviews,SUM(p.click_count) AS clicks,
 ROUND(100.0*SUM(CASE WHEN p.is_exit_page THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) AS exit_pct
FROM fact_pageviews p JOIN dim_page d ON d.page_key=p.page_key
GROUP BY d.page_url ORDER BY pageviews DESC,d.page_url;
