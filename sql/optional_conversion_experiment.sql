-- Optional extension, not part of the supplied seven-table model.
-- Apply optional_hardening_postgresql.sql first for BIGINT session IDs.
-- New source data required; do not invent timestamps for historical rows.
ALTER TABLE fact_pageviews ADD COLUMN event_ts TIMESTAMP WITH TIME ZONE;
CREATE TABLE dim_conversion_type (
 conversion_type_key INTEGER PRIMARY KEY,
 conversion_type VARCHAR(80) NOT NULL UNIQUE
);
CREATE TABLE fact_conversion (
 conversion_id BIGINT PRIMARY KEY,
 session_id BIGINT NOT NULL,
 user_key INTEGER NOT NULL REFERENCES dim_user(user_key),
 conversion_type_key INTEGER NOT NULL REFERENCES dim_conversion_type(conversion_type_key),
 converted_at TIMESTAMP WITH TIME ZONE NOT NULL,
 conversion_value DECIMAL(18,2),
 currency CHAR(3),
 CHECK (conversion_value IS NULL OR conversion_value>=0),
 CHECK ((conversion_value IS NULL AND currency IS NULL) OR (conversion_value IS NOT NULL AND currency IS NOT NULL))
);
CREATE INDEX idx_conversion_session_time ON fact_conversion(session_id,converted_at);
-- One assignment per experiment and stable randomized unit; exposure tracking is separate.
CREATE TABLE experiment_assignment (
 experiment_id VARCHAR(100) NOT NULL,
 randomization_unit_id VARCHAR(128) NOT NULL,
 variant VARCHAR(80) NOT NULL,
 assigned_at TIMESTAMP WITH TIME ZONE NOT NULL,
 PRIMARY KEY(experiment_id,randomization_unit_id)
);
-- Example pre-conversion path; each conversion is independent, not a unique visit count.
SELECT c.conversion_id,p.page_sequence,d.page_url
FROM fact_conversion c JOIN fact_pageviews p ON p.session_id=c.session_id AND p.event_ts<c.converted_at
JOIN dim_page d ON d.page_key=p.page_key
ORDER BY c.conversion_id,p.page_sequence;
