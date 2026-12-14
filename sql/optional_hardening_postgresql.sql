-- Optional PostgreSQL migration for the original schema, after validating data.
-- Use a maintenance window and review lock / rewrite costs before deployment.
BEGIN;
ALTER TABLE fact_sessions ALTER COLUMN session_fact_key TYPE BIGINT, ALTER COLUMN session_id TYPE BIGINT;
ALTER TABLE fact_pageviews ALTER COLUMN session_id TYPE BIGINT;
ALTER TABLE fact_sessions ADD CONSTRAINT uq_sessions_business UNIQUE(session_id);
ALTER TABLE fact_pageviews ADD CONSTRAINT uq_pageview_business UNIQUE(pageview_id),
 ADD CONSTRAINT uq_pageview_session_sequence UNIQUE(session_id,page_sequence),
 ADD CONSTRAINT ck_pageview_nonnegative CHECK(time_on_page_seconds>=0 AND click_count>=0 AND page_sequence>=1);
ALTER TABLE fact_sessions ADD CONSTRAINT ck_session_measures CHECK(pageview_count>=1 AND session_duration_seconds>=0),
 ADD CONSTRAINT ck_session_bounce CHECK(is_bounce=(pageview_count=1));
COMMIT;
-- Original foreign keys use ON DELETE CASCADE. In production, review and replace
-- with RESTRICT/NO ACTION as appropriate; plan privacy erasure separately.
-- Do not add a fact-to-fact FK without considering independent loading and retention.
