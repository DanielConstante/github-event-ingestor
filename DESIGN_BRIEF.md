# Design Brief — GitHub Event Ingestion Service

## How I Understood the Problem

This is a data pipeline problem, not a web application problem. The moment I read it, I thought about the work I've done building bulk processing systems — at Locums.com we process 1,000+ job postings monthly through background pipelines, and the failure modes are always the same: external APIs misbehave, data is partially malformed, processes restart mid-run, and someone expects the numbers to be consistent when they query later.

The core challenge here isn't fetching data — that's straightforward. The challenge is doing it reliably against an unauthenticated API with a 60 request/hour ceiling, enriching records without hammering that ceiling, and making the whole thing safe to restart at any point without producing garbage data.

I've built rate-limited API clients before, including in WaveBudget where Plaid and Stripe both enforce aggressive rate limits. The pattern is always the same: respect the headers, stop proactively before you get cut off, and make every operation idempotent so a restart is indistinguishable from a first run.

---

## Architecture

The service is structured around three focused objects that each own one concern:

**GithubClient** handles all HTTP communication with GitHub. It reads `X-RateLimit-Remaining` and `X-RateLimit-Reset` on every response and raises a typed `RateLimitError` before the quota hits zero. It knows nothing about the database or business logic — it is purely an HTTP boundary.

**EventIngestor** orchestrates the ingest cycle. It reads the last ETag from `IngestionCursor`, passes it to GithubClient, and on a 304 response skips the run entirely — free request, zero quota consumed. On a 200 it filters for PushEvents, persists them in a single batch using PostgreSQL's `INSERT ... ON CONFLICT DO NOTHING`, and stores the new ETag for next time. It catches `RateLimitError`, sleeps until the reset window, and retries without any external coordination. One bad event in a batch of 30 does not abort the other 29.

**IngestionCursor** is a small key-value table that persists state across restarts. Currently it holds the ETag for the events feed. This is intentionally minimal — it's not a job queue or scheduler, just durable state that would otherwise be lost when the container restarts.

**EventEnricher** handles enrichment separately and deliberately. After events are persisted, it looks up unenriched records and resolves actor and repository data — but only by calling the GitHub API for records not already in the database. On a warm system, most actors and repos already exist and enrichment costs near-zero additional API calls. The deduplication is structural, not a feature I bolted on.

The entry point is `bin/ingest`, which runs the ingestor in a poll loop with configurable interval and handles `SIGTERM` gracefully so Docker can shut it down without corrupting in-progress writes.

---

## Data Model

I kept the schema straightforward. `push_events` holds both structured queryable columns (`github_id`, `repo_id`, `ref`, `head`, `before`, `push_id`) and the full raw payload as `jsonb`. I use `jsonb` specifically — not `json` or `text` — because PostgreSQL stores it in binary format, it's indexable, and it's significantly faster to read back. I've used this pattern at Locums.com for storing CV data where we need both structured queries and the ability to re-derive fields without a migration.

The unique index on `github_id` is the idempotency guarantee. It means I can run ingestion twice, restart mid-run, or reprocess the same batch and the database ends up in exactly the same state. I consider this non-negotiable for any pipeline that runs unattended.

`actors` and `repositories` are enrichment tables. They hold `github_id` as a unique key and full `raw_payload` alongside structured fields. The `find_by(github_id:)` check before any API call is what keeps enrichment from amplifying into the rate limit on repeated runs.

---

## Rate Limit Strategy

Unauthenticated GitHub API gives 60 requests per hour per IP. That sounds tight, but the math works in our favor after the first run.

The first run is the expensive one — potentially 1 + 30 (actors) + 30 (repos) = 61 requests if every event is new and every actor and repo is unique. The client will hit the rate limit during this run, sleep until the reset window, and continue. This is expected and documented behavior, not a failure.

Every subsequent run costs roughly 1–5 requests because enrichment is cached by `github_id`. I've seen this same pattern with Plaid in WaveBudget — the first sync is heavy, everything after is incremental.

On top of enrichment caching, the service uses ETag-based conditional requests on the events feed. When the feed hasn't changed since the last poll, GitHub returns `304 Not Modified` with no body — and critically, this does not count against the 60 req/hour quota. On a busy system during off-peak hours, the majority of polls can return 304, meaning the quota is effectively unlimited for our purposes. The ETag is stored in `ingestion_cursors` so it survives container restarts.

I check `X-RateLimit-Remaining <= 1` rather than `== 0` because at zero you've already made the exhausting request. Checking at one means we stop one call early and avoid getting hard-blocked mid-enrichment. The client also handles HTTP 429 (secondary rate limit) via `Retry-After` and HTTP 403 rate limit responses for completeness.

I chose `sleep` over queuing background jobs intentionally for this scope. The ingestor runs in its own Docker service and the poll interval is configurable. Adding Sidekiq would introduce Redis as a dependency and operational complexity that isn't justified for a single-source ingestion job. If this service needed to fan out across multiple GitHub orgs or process webhooks at volume, that decision would flip immediately.

---

## Durability and Restart Safety

Every external API call goes through `GithubClient`. There is no `HTTP.get` or `Faraday.new` anywhere else in the codebase. This means rate limit handling, error handling, and timeout configuration are all in one place — which I learned the hard way matters when you need to change behavior under load.

`insert_all` with `ON CONFLICT DO NOTHING` means the database is the arbiter of uniqueness, not the application layer. I've seen race conditions in systems that rely on application-level `find_or_create_by` under concurrent load — at Locums.com we migrated several pipelines to database-level constraints after exactly this class of issue. The `RecordNotUnique` rescue in the enricher handles the edge case where two processes attempt to create the same actor simultaneously.

The service will not crash-loop. Each layer has its own error boundary: the client raises typed errors, the ingestor catches them and decides whether to retry or skip the run, the enricher handles per-record failures without aborting the batch, and `bin/ingest` has a top-level rescue that keeps the loop alive regardless.

---

## What I Intentionally Did Not Build

**Authentication.** The brief explicitly calls for unauthenticated access. Adding a token would increase the rate limit to 5,000/hour, but it would also add secret management complexity that isn't part of the requirements.

**Background job queue.** Sidekiq or Solid Queue would enable fan-out enrichment and non-blocking processing. For a single-source ingestion job running on a 30-second interval, the overhead isn't justified. The architecture makes it straightforward to add — `EventEnricher` is already a standalone service that could be enqueued rather than called inline.

**Admin UI or HTTP endpoints.** The brief asks for an internal service, not a user-facing product. Rails is running in API-only mode and the only entry point is `bin/ingest`. A status endpoint for health checks would be a natural addition, but it's not in scope.

**Metrics.** Logs are sufficient for this exercise. In a production system I'd instrument with counters for events ingested, enrichments skipped (cache hits), rate limit encounters, and error rates — and ship those to Datadog or Prometheus. That's the difference between a service you can observe and one you can actually monitor.

---

## Stack

Ruby on Rails 7.2 (API-only) · PostgreSQL 16 · Docker + Docker Compose · Faraday · RSpec · WebMock

The Rails choice is driven by the brief. API-only mode keeps the footprint lean — no asset pipeline, no view layer. The service object pattern I've used extensively at Locums.com (50+ service objects across that codebase) maps directly to this problem: each concern is isolated, injectable, and independently testable.
