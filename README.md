# Website Clickstream Analytics

A dimensional data warehouse design for a digital media company's marketing and product analytics. It models page engagement, acquisition channels, sessions and subscription conversion outcomes without storing every click as a separate fact.

**Project type:** dimensional modeling case study with runnable local SQL examples. **Difficulty:** Medium. **Recommended database:** PostgreSQL. No production website, streaming infrastructure or live BI deployment is claimed.

## Business context

A publisher wants to understand how readers discover content, navigate pages and become subscribers. The scenario targets 100M+ pageviews per day, sessions with 1–100+ views, a 30-minute inactivity timeout, real-time and historical reporting, and marketing attribution. These are design requirements, not benchmarks.

- Which acquisition channels and landing pages produce the highest session conversion rates?
- Which pages are visited in converting sessions?
- How does engagement vary by device, user cohort and campaign?
- What proportion of sessions bounce, and how do those rates change over time?

## Original entity relationship diagram

<p align="center"><img src="assets/erd.png" alt="Original Website Clickstream Analytics ERD: two facts and five conformed dimensions" width="800"></p>

The transparent PNG preserves the supplied layout; the unedited WebP is in `assets/erd-original.webp`. The screenshot has reversed cardinality annotations and overlapping table boundaries (the pageview bounce field is partially obscured). The SQL and JSON are the authoritative model: each fact foreign key refers to one dimension row, and each dimension row can be referenced by many facts. Both source files are preserved byte-for-byte.

```mermaid
erDiagram
    DIM_DATE ||--o{ FACT_PAGEVIEWS : event_date
    DIM_DATE ||--o{ FACT_SESSIONS : session_start_date
    DIM_PAGE ||--o{ FACT_PAGEVIEWS : visited_page
    DIM_PAGE ||--o{ FACT_SESSIONS : landing_page
    DIM_TRAFFIC_SOURCE ||--o{ FACT_PAGEVIEWS : acquisition
    DIM_TRAFFIC_SOURCE ||--o{ FACT_SESSIONS : acquisition
    DIM_USER ||--o{ FACT_PAGEVIEWS : visitor
    DIM_USER ||--o{ FACT_SESSIONS : visitor
    DIM_DEVICE ||--o{ FACT_PAGEVIEWS : device
    DIM_DEVICE ||--o{ FACT_SESSIONS : device
```

## Data model and grain

Seven tables, 52 columns and ten foreign keys form a fact constellation (galaxy schema): two stars sharing five conformed dimensions.

| Table | Grain | Columns | Key attributes |
|---|---|---:|---|
| `fact_pageviews` | One row per pageview | 14 | Pageview ID, session ID, sequence, click count, time on page, landing/exit/bounce flags |
| `fact_sessions` | One row per session | 11 | Session ID, pageview count, duration, bounce and conversion flags |
| `dim_date` | One row per calendar date | 7 | Date, weekday, month, quarter, year, weekend |
| `dim_page` | One row per modeled page | 5 | URL, type, section, title |
| `dim_traffic_source` | One row per modeled source/medium/campaign/channel combination | 5 | Source, medium, UTM campaign, channel group |
| `dim_user` | One row per modeled user record | 6 | Business ID, cohort, signup date, country, type |
| `dim_device` | One row per modeled device configuration | 4 | Device type, browser, operating system |

Both facts use surrogate primary keys. `session_id` is a degenerate dimension shared by the two facts; `pageview_id` is also a source identifier stored in the fact. There is no separate session dimension: measurable session attributes belong in the session fact. Date and Page serve distinct roles across the two facts (event date vs session start date; viewed page vs landing page). `dim_page` and `dim_user` have no validity intervals in the original model, so do not claim SCD Type 2 is implemented.

The pageview fact retains ordered page paths and aggregated click counts. It cannot reconstruct the exact order or target of individual clicks. The session fact avoids repeatedly grouping billions of detailed rows when calculating session-level KPIs.

## Source-to-target design (proposed)

```mermaid
flowchart LR
  A[Page_View and Click events] --> B[Normalize and deduplicate]
  U[User and acquisition metadata] --> B
  B --> C[Event-time sessionization]
  C --> P[Pageview fact]
  C --> S[Session fact]
  P --> R[Marketing analytics]
  S --> R
```

This repository starts at the dimensional warehouse; the upstream steps in this diagram are design guidance, not implemented streaming services.

- Use a stable source event ID to deduplicate retries. Aggregate click records at pageview grain using an explicit pageview ID; do not infer a click's page solely from proximity in time.
- Use a consented pseudonymous browser/device identity for anonymous sessionization; merge authenticated identities only under an explicit policy. Session identifiers must be globally unique in this example. A sentinel user key represents unknown identity, not one unique visitor.
- Sort by event time with stable tie breakers. A gap of 30 minutes or more starts a new session in the proposed policy. Allow late events with a documented correction window; late arrivals can revise or merge sessions. Emit provisional summaries separately from finalized metrics.
- Resolve dimension keys before facts and retain an unknown member for missing metadata. The demo fixes traffic source, user and device at session entry. Production event-level attributes may vary; adapt checks and definitions accordingly.
- Compute `page_sequence`, landing/exit flags, counts, duration and bounce after session finalization. Store date keys in UTC here, using the pageview event date and the session's first pageview date. Sessions crossing midnight remain one session. The original model has no event timestamp: retain event time upstream or extend the warehouse.
- Derive conversion flags from an authoritative, deduplicated subscription outcome within the agreed attribution window. A session boolean only supports at-least-one conversion; it does not retain how many, when, what kind or value.

## Metric definitions

| Metric | Definition |
|---|---|
| Pageviews | Count of pageview fact rows |
| Clicks | Sum of pageview click counts |
| Sessions | Count of unique session fact rows |
| Bounce rate | Bounced sessions / eligible sessions × 100 |
| Session conversion rate | Sessions with at least one conversion / eligible sessions × 100 |
| Known-visitor conversion rate | Distinct known users with a converting session / distinct known users with a session, over the same reporting period |
| Pages per session | Sum of session pageview counts / session count |
| Average session duration | Sum of session duration / session count |
| Page exit share | Exit pageviews / all pageviews for a page |

Demo definition: a bounce is a single-pageview session, even if it has clicks or a conversion. This is a deliberately simple business definition, not a claim to match GA4 engagement metrics. Duration uses the supplied summary measure; a one-page session without a reliable end event may have zero observed duration. All percentages use NULLIF on denominators. Averages and ratios are non-additive; combine their base counts/sums, not precomputed percentages. Distinct users also cannot be summed across days. Counts and durations are additive only at compatible grain and definition; page durations are not necessarily session durations.

### Why two facts?

Example: session 101 contains three pageviews and one conversion flag. Joining the facts on session ID produces three rows; summing that flag after the join would count three conversions instead of one converting session. Use `fact_sessions` for session KPIs. For combined reporting, aggregate each fact independently to a compatible date/channel grain and combine the aggregates. For page paths, the one-to-many join is intentional; order by `page_sequence`.

A converting session's pages are not necessarily all pre-conversion pages. For true pre-conversion paths, use event and conversion timestamps and compare them. Multi-touch attribution requires a defined touchpoint sequence, attribution window and credit rule; a UTM campaign field by itself is not a full attribution model.

### Synthetic example results

The included dataset contains six sessions, twelve pageviews and fourteen clicks. Two sessions bounce and two convert, so overall bounce and session conversion rates are each 33.33%; pages/session is 2.00. Session 106 crosses midnight. One session uses an unknown/anonymous user sentinel. These are local synthetic results, not production performance.

| Source | Sessions | Bounces | Converted sessions | Bounce rate | Session conversion rate |
|---|---:|---:|---:|---:|---:|
| Google | 3 | 1 | 1 | 33.33% | 33.33% |
| Facebook | 2 | 0 | 1 | 0.00% | 50.00% |
| Direct | 1 | 1 | 0 | 100.00% | 0.00% |

These tiny samples do not establish meaningful marketing comparisons.

## Repository structure

```text
assets/erd.png                         Transparent original diagram
assets/erd-original.webp               Original unedited screenshot
model/schema.json                      Original editable model
sql/schema.sql                         Original PostgreSQL-style DDL
sql/sample_data.sql                    Synthetic examples
sql/analytics_queries.sql              Ten analytical queries
sql/quality_checks.sql                 Ten zero-row quality checks
sql/optional_hardening_postgresql.sql  Proposed constraints and BIGINT keys
sql/optional_conversion_experiment.sql Proposed conversion/experiment extension
tests/validate.py                      Local validation without dependencies
docs/local-validation.json              Actual local results
README.md
.gitignore
```

## Run locally (Python 3, standard library only)

```bash
python tests/validate.py
```

The validator converts only the original ALTER TABLE ADD FOREIGN KEY statements into inline SQLite constraints in memory, compares SQL metadata against JSON, inserts sample data, executes ten analytical queries and ten zero-row checks, and runs two negative tests. The original SQL is unchanged. SQLite does not enforce PostgreSQL types identically; this is not a PostgreSQL integration test.

## Run on PostgreSQL

Use an empty disposable database and your own configured authentication. These commands are proposed, not tested against a live PostgreSQL server here.

```bash
createdb website_clickstream
psql -v ON_ERROR_STOP=1 -d website_clickstream -f sql/schema.sql
psql -v ON_ERROR_STOP=1 -d website_clickstream -f sql/sample_data.sql
psql -v ON_ERROR_STOP=1 -d website_clickstream -f sql/analytics_queries.sql
psql -v ON_ERROR_STOP=1 -d website_clickstream -f sql/quality_checks.sql
```

Sample loading is not idempotent; run once in a clean database. Optional migrations should be reviewed and applied separately, not blindly included in the setup.

## Scaling and production design

At 100M views/day, average ingress is about 1,157 views/second, and annual volume is about 36.5B pageviews (365-day year). At an illustrative 200 bytes per encoded row this is 20 GB/day before indexes, replication and compression. Size storage and throughput from measured row widths and peaks. A single demo PostgreSQL database is not a demonstrated production solution at this scale.

- Use BIGINT or another durable globally unique key for session IDs and surrogate fact IDs; a signed 32-bit global counter is inadequate long term at this scale. Preserve business-key uniqueness and deterministic replay.
- Consider date-partitioned columnar warehouse/lakehouse facts and targeted clustering or indexes according to measured access patterns. Keep frequently queried daily aggregates with separate counts and sums. Evaluate any changes to uniqueness and foreign keys when partitioning.
- Publish session summaries incrementally and reconcile against detailed events. Define reporting freshness, watermark, retention and backfill policies. Never drop late events silently.
- Preserve facts from accidental cascading dimension deletion. Apply explicit retention and privacy erasure policies. Avoid URLs or UTM strings containing personal data; use minimization, access controls and consent-aware tracking.
- Add data quality monitoring for missing references, duplicate IDs, metric reconciliation, session boundary correctness and late arrival rates. Do not claim indexing alone guarantees fast queries at this scale.

## Optional extensions vs original model

The supplied walkthrough discusses three facts and seven dimensions, SCD Type 2 and A/B versions. The uploaded SQL and JSON implement two facts and five dimensions only. `sql/optional_conversion_experiment.sql` provides a separate conversion fact, conversion type lookup, pageview event timestamp and experiment assignment table as a PostgreSQL-oriented example. For production experimentation, add exposure events, assignment integrity checks, eligibility, observation windows and analysis at the randomized unit. Conversion event data is not supplied. These extensions are not part of the tested baseline.

For historical user and page attributes, add surrogate versions with effective timestamp and exclusive end timestamp, enforce non-overlap, and resolve facts as of event time. Consider a separate time-of-day dimension if useful. SCD2 and time dimension are design recommendations, not implemented here. Existing dates cannot reconstruct lost event timestamps.

## Validation and attribution

See `docs/local-validation.json` for executed sample results. No live production pipeline, PostgreSQL deployment, 100M/day load test, dashboard, or experiment has been deployed. This repository is based on the supplied Website Clickstream Analytics learning challenge, solution walkthrough, SQL, JSON and reference diagram. Additional examples and explanations are educational adaptations. Verify permissions before publicly redistributing source material; no blanket third-party license is asserted.
