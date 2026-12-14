CREATE TABLE "dim_date" (
	"date_key" INTEGER NOT NULL UNIQUE,
	"full_date" DATE NOT NULL UNIQUE,
	"day_of_week" INTEGER NOT NULL,
	"month" INTEGER NOT NULL,
	"quarter" INTEGER NOT NULL,
	"year" INTEGER NOT NULL,
	"is_weekend" BOOLEAN NOT NULL,
	PRIMARY KEY("date_key")
);

CREATE TABLE "dim_page" (
	"page_key" INTEGER NOT NULL UNIQUE,
	"page_url" VARCHAR(255) NOT NULL,
	"page_type" VARCHAR(255) NOT NULL,
	"site_section" VARCHAR(255) NOT NULL,
	"page_title" VARCHAR(255) NOT NULL,
	PRIMARY KEY("page_key")
);

CREATE TABLE "dim_traffic_source" (
	"traffic_source_key" INTEGER NOT NULL UNIQUE,
	"traffic_source" VARCHAR(255) NOT NULL,
	"medium" VARCHAR(255) NOT NULL,
	"utm_campaign" VARCHAR(255),
	"channel_group" VARCHAR(255) NOT NULL,
	PRIMARY KEY("traffic_source_key")
);

CREATE TABLE "dim_user" (
	"user_key" INTEGER NOT NULL UNIQUE,
	"user_id" INTEGER NOT NULL,
	"user_cohort" VARCHAR(255) NOT NULL,
	"signup_date" DATE,
	"country" VARCHAR(255) NOT NULL,
	"user_type" VARCHAR(255) NOT NULL,
	PRIMARY KEY("user_key")
);

CREATE TABLE "dim_device" (
	"device_key" INTEGER NOT NULL UNIQUE,
	"device_type" VARCHAR(255) NOT NULL,
	"browser" VARCHAR(255) NOT NULL,
	"operating_system" VARCHAR(255) NOT NULL,
	PRIMARY KEY("device_key")
);

CREATE TABLE "fact_pageviews" (
	"pageview_fact_key" BIGINT NOT NULL UNIQUE,
	"date_key" INTEGER NOT NULL,
	"page_key" INTEGER NOT NULL,
	"traffic_source_key" INTEGER NOT NULL,
	"user_key" INTEGER NOT NULL,
	"device_key" INTEGER NOT NULL,
	"pageview_id" BIGINT NOT NULL,
	"session_id" INTEGER NOT NULL,
	"time_on_page_seconds" INTEGER NOT NULL,
	"click_count" INTEGER NOT NULL,
	"page_sequence" INTEGER NOT NULL,
	"is_landing_page" BOOLEAN NOT NULL,
	"is_exit_page" BOOLEAN NOT NULL,
	"is_bounce" BOOLEAN NOT NULL,
	PRIMARY KEY("pageview_fact_key")
);

CREATE TABLE "fact_sessions" (
	"session_fact_key" INTEGER NOT NULL UNIQUE,
	"date_key" INTEGER NOT NULL,
	"landing_page_key" INTEGER NOT NULL,
	"traffic_source_key" INTEGER NOT NULL,
	"user_key" INTEGER NOT NULL,
	"device_key" INTEGER NOT NULL,
	"session_id" INTEGER NOT NULL,
	"pageview_count" INTEGER NOT NULL,
	"session_duration_seconds" INTEGER NOT NULL,
	"is_bounce" BOOLEAN NOT NULL,
	"has_conversion" BOOLEAN NOT NULL,
	PRIMARY KEY("session_fact_key")
);

ALTER TABLE "fact_pageviews"
ADD FOREIGN KEY("date_key") REFERENCES "dim_date"("date_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_pageviews"
ADD FOREIGN KEY("page_key") REFERENCES "dim_page"("page_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_pageviews"
ADD FOREIGN KEY("traffic_source_key") REFERENCES "dim_traffic_source"("traffic_source_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_pageviews"
ADD FOREIGN KEY("user_key") REFERENCES "dim_user"("user_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_pageviews"
ADD FOREIGN KEY("device_key") REFERENCES "dim_device"("device_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_sessions"
ADD FOREIGN KEY("date_key") REFERENCES "dim_date"("date_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_sessions"
ADD FOREIGN KEY("landing_page_key") REFERENCES "dim_page"("page_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_sessions"
ADD FOREIGN KEY("traffic_source_key") REFERENCES "dim_traffic_source"("traffic_source_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_sessions"
ADD FOREIGN KEY("user_key") REFERENCES "dim_user"("user_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_sessions"
ADD FOREIGN KEY("device_key") REFERENCES "dim_device"("device_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

-- Indexes on foreign key columns
CREATE INDEX "idx_fact_pageviews_date_key" ON "fact_pageviews"("date_key");
CREATE INDEX "idx_fact_pageviews_page_key" ON "fact_pageviews"("page_key");
CREATE INDEX "idx_fact_pageviews_traffic_source_key" ON "fact_pageviews"("traffic_source_key");
CREATE INDEX "idx_fact_pageviews_user_key" ON "fact_pageviews"("user_key");
CREATE INDEX "idx_fact_pageviews_device_key" ON "fact_pageviews"("device_key");
CREATE INDEX "idx_fact_sessions_date_key" ON "fact_sessions"("date_key");
CREATE INDEX "idx_fact_sessions_landing_page_key" ON "fact_sessions"("landing_page_key");
CREATE INDEX "idx_fact_sessions_traffic_source_key" ON "fact_sessions"("traffic_source_key");
CREATE INDEX "idx_fact_sessions_user_key" ON "fact_sessions"("user_key");
CREATE INDEX "idx_fact_sessions_device_key" ON "fact_sessions"("device_key");

-- Relationships as drawn
-- fact_pageviews.date_key -> dim_date.date_key (many-to-one)
-- fact_pageviews.page_key -> dim_page.page_key (many-to-one)
-- fact_pageviews.traffic_source_key -> dim_traffic_source.traffic_source_key (many-to-one)
-- fact_pageviews.user_key -> dim_user.user_key (many-to-one)
-- fact_pageviews.device_key -> dim_device.device_key (many-to-one)
-- fact_sessions.date_key -> dim_date.date_key (many-to-one)
-- fact_sessions.landing_page_key -> dim_page.page_key (many-to-one)
-- fact_sessions.traffic_source_key -> dim_traffic_source.traffic_source_key (many-to-one)
-- fact_sessions.user_key -> dim_user.user_key (many-to-one)
-- fact_sessions.device_key -> dim_device.device_key (many-to-one)