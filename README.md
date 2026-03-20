# GitHub Event Ingestion Service

A Rails API service that ingests GitHub Push events from the public events feed, enriches them with actor and repository data, and persists everything to PostgreSQL for querying and analysis.

**Stack:** Ruby on Rails 7.2 (API-only) · PostgreSQL 16 · Docker · Faraday

---

## Requirements

- Docker Desktop (macOS or Windows)
- Docker Compose v2

That's it. Ruby and PostgreSQL do not need to be installed locally.

---

## Start the System

```bash
docker compose up --build
```

This will:
- Build the Rails application image
- Start PostgreSQL
- Run `db:prepare` (creates the database and runs all migrations automatically)
- Start the Rails server on port 3000

On first run the build takes ~2 minutes. Subsequent starts are fast.

---

## Run Ingestion

Runs one ingestion cycle then exits:

```bash
docker compose run --rm ingest
```

The ingest service will:
1. Fetch up to 30 events from `https://api.github.com/events`
2. Filter and persist only `PushEvent` types
3. Enrich each event with actor and repository data from GitHub
4. Exit cleanly

> **Note:** GitHub's unauthenticated API allows 60 requests/hour. The first run may take more than one hour to complete if all 30 events are new and require enrichment. This is expected — the service will log when it hits the rate limit and when it resumes.

To run continuously on a 30-second poll interval:

```bash
docker compose up ingest
```

---

## Run Tests

```bash
docker compose run --rm test
```

Expected output:

```
24 examples, 0 failures
```

---

## How to Verify It's Working

### 1. Watch the logs

```bash
docker compose logs -f ingest
```

A successful ingestion run looks like this:

```
2024-01-01T12:00:00.000Z INFO  [Ingest] Starting — poll interval: 30s | run_once: true
2024-01-01T12:00:00.001Z INFO  [EventIngestor] Starting ingestion run
2024-01-01T12:00:01.200Z INFO  [GithubClient] Fetching https://api.github.com/events
2024-01-01T12:00:02.100Z INFO  [GithubClient] Received 30 events
2024-01-01T12:00:02.101Z INFO  [EventIngestor] 8 PushEvents out of 30 total events
2024-01-01T12:00:02.350Z INFO  [EventIngestor] Saved: 8 new | Skipped: 0 duplicate(s)
2024-01-01T12:00:02.351Z INFO  [EventEnricher] Enriching 8 event(s)
2024-01-01T12:00:03.100Z INFO  [GithubClient] Fetching https://api.github.com/users/someuser
2024-01-01T12:00:04.200Z INFO  [GithubClient] Fetching https://api.github.com/repos/someuser/somerepo
2024-01-01T12:00:08.400Z INFO  [EventEnricher] Enrichment complete
2024-01-01T12:00:08.401Z INFO  [EventIngestor] Ingestion run complete
2024-01-01T12:00:08.402Z INFO  [Ingest] Shutdown complete
```

If the rate limit is hit you will see:

```
2024-01-01T12:00:05.000Z WARN  [GithubClient] Rate limit near zero (1 remaining). Sleeping 3542s until reset.
2024-01-01T12:00:05.001Z WARN  [EventIngestor] Rate limited — sleeping 3542s then retrying
```

The service will resume automatically after the wait.

On a second run, enrichment skips known actors and repos:

```
2024-01-01T12:30:02.101Z INFO  [EventIngestor] 6 PushEvents out of 30 total events
2024-01-01T12:30:02.350Z INFO  [EventIngestor] Saved: 2 new | Skipped: 4 duplicate(s)
2024-01-01T12:30:02.351Z INFO  [EventEnricher] Enriching 2 event(s)
```

When the events feed hasn't changed (ETag cache hit):

```
2024-01-01T12:30:00.001Z INFO  [GithubClient] Fetching https://api.github.com/events (conditional)
2024-01-01T12:30:00.800Z INFO  [GithubClient] 304 Not Modified — feed unchanged, no quota used
2024-01-01T12:30:00.801Z INFO  [EventIngestor] Feed unchanged (304) — no new events
```

### 2. Query the database

Connect to PostgreSQL:

```bash
docker compose exec db psql -U github_ingest -d github_ingest_development
```

Check push events:

```sql
SELECT id, github_id, ref, head, created_at
FROM push_events
ORDER BY created_at DESC
LIMIT 10;
```

Check enrichment (events with actor and repo associated):

```sql
SELECT
  pe.github_id,
  pe.ref,
  a.login         AS actor,
  r.full_name     AS repository
FROM push_events pe
LEFT JOIN actors       a ON a.id = pe.actor_id
LEFT JOIN repositories r ON r.id = pe.repository_id
ORDER BY pe.created_at DESC
LIMIT 10;
```

Check actors and repositories populated:

```sql
SELECT COUNT(*) FROM actors;
SELECT COUNT(*) FROM repositories;
```

### 3. What to expect

| Run | push_events | actors | repositories |
|-----|-------------|--------|--------------|
| After first run | 1–30 rows | 1–10 rows | 1–10 rows |
| After second run | additional new events | same or slightly more | same or slightly more |

Counts vary based on live GitHub activity. Duplicate events are silently skipped — running ingestion multiple times will not create duplicate records.

---

## Grep-Friendly Log Filtering

```bash
# See only rate limit events
docker compose logs -f | grep "Rate limit"

# See only errors
docker compose logs -f | grep "ERROR"

# See only GithubClient calls
docker compose logs -f | grep "\[GithubClient\]"

# See ingestion summaries
docker compose logs -f | grep "Saved:"
```

---

## Environment Variables

| Variable | Default | Description |
|---|---|---|
| `DATABASE_URL` | set in compose | PostgreSQL connection string |
| `GITHUB_POLL_INTERVAL` | `30` | Seconds between ingestion runs |
| `INGEST_ONCE` | `true` | Set to `false` to run continuously |
| `RAILS_LOG_TO_STDOUT` | `true` | Enables stdout logging for Docker |

---

## Project Structure

```
app/services/
  github_client.rb     # HTTP boundary — all GitHub API calls + ETag support
  event_ingestor.rb    # Orchestrates fetch → filter → persist → enrich
  event_enricher.rb    # Resolves actor and repo data, caches by github_id

app/models/
  push_event.rb        # Structured fields + raw jsonb payload
  actor.rb             # Enriched contributor data
  repository.rb        # Enriched repository data
  ingestion_cursor.rb  # Persists ETag across restarts

bin/ingest             # CLI entry point with poll loop and SIGTERM handling
```

See [DESIGN_BRIEF.md](DESIGN_BRIEF.md) for architecture decisions and tradeoffs.

---

## Testing Strategy

```bash
docker compose run --rm test
```

**31 examples, 0 failures**

### What is tested and why

**GithubClient** — Fully unit tested with WebMock. Every HTTP scenario has a dedicated test: successful response with ETag, 304 Not Modified, rate limit exhaustion, HTTP 429, HTTP 500, malformed JSON, and network timeouts. This is the most critical boundary in the system — if it mishandles a rate limit response, the entire service breaks. I test it in complete isolation so regressions are caught without touching the network.

**EventIngestor** — Unit tested with a mock client. Tests cover the full run lifecycle: PushEvent filtering, batch persistence, ETag cursor storage, 304 no-op handling, duplicate idempotency, rate limit retry, API error graceful handling, and network error handling. The ingestor is the orchestrator — it coordinates every other piece, so its error handling paths matter as much as the happy path.

**EventEnricher** — Unit tested with a mock client. Tests cover: new actor/repo creation via API, DB cache hit (no API call made), partial failure (actor fails but repo still enriches), batch enrichment via `enrich_pending`, and the no-op case when all events are already enriched. The key behavior being protected is the DB-first deduplication — the test that verifies no API call is made for a known actor is the most important one in the suite.

### What is not tested and why

**`bin/ingest`** — The poll loop and SIGTERM handling are not unit tested. Testing process signal handling requires spawning subprocesses, which adds infrastructure complexity that isn't justified for this scope. The behavior is straightforward and verifiable by running `docker compose run --rm ingest`.

**Database migrations** — Rails migration testing is low value for this codebase. The schema is simple and the constraints are enforced by model validations in tests.

**End-to-end against live GitHub API** — Not included intentionally. Live API tests are flaky by nature (rate limits, network, changing data) and make CI unpredictable. WebMock stubs give deterministic coverage of all HTTP scenarios without the instability.
