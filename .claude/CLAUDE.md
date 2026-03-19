# StrongMind GitHub Ingestion Service

## Goal & Context

This project is both a **technical assessment submission** and **Principal Engineer interview preparation**.

Every task here has two layers:
1. **Make it work** — fulfill the acceptance criteria
2. **Make it PE-quality** — demonstrate architecture thinking, tradeoffs, observability, and Rails depth

Target role: **Principal Engineer (Ruby) at StrongMind**
Signal to demonstrate: system design judgment, not just implementation speed.

---

## Project Overview

Internal service that ingests GitHub Push events, enriches them with actor/repo data,
and stores them in PostgreSQL for future querying and analysis.

**Stack:** Ruby on Rails (API-only) · PostgreSQL · Docker + Docker Compose
**GitHub Source:** `https://api.github.com/events` (unauthenticated)

---

## Project Structure

```
app/
├── .claude/CLAUDE.md          ← this file
├── DESIGN_BRIEF.md            ← architecture & tradeoffs (deliver with submission)
├── README.md                  ← setup & verification instructions
├── docker-compose.yml
├── Dockerfile
├── .env.example
│
├── app/
│   ├── controllers/
│   │   └── api/
│   │       └── v1/
│   │           └── events_controller.rb    ← optional HTTP trigger endpoint
│   ├── jobs/
│   │   ├── ingest_events_job.rb            ← fetch & filter PushEvents
│   │   └── enrich_event_job.rb             ← fetch actor & repo detail
│   ├── models/
│   │   ├── push_event.rb                   ← structured fields + raw JSON
│   │   ├── actor.rb                        ← enriched contributor data
│   │   └── repository.rb                   ← enriched repo data
│   └── services/
│       ├── github_client.rb                ← HTTP client, rate-limit handling
│       ├── event_ingestor.rb               ← orchestrates fetch → filter → persist
│       └── event_enricher.rb              ← fetches actor/repo URLs from payload
│
├── bin/
│   └── ingest                             ← CLI entry point (used by docker compose run)
│
├── config/
│   ├── database.yml
│   └── initializers/
│       └── logger.rb                      ← structured stdout logging
│
├── db/
│   └── migrate/
│       ├── 001_create_push_events.rb
│       ├── 002_create_actors.rb
│       └── 003_create_repositories.rb
│
└── spec/ (or test/)
    ├── services/
    │   ├── github_client_spec.rb
    │   └── event_ingestor_spec.rb
    └── models/
        └── push_event_spec.rb
```

---

## Data Model

### push_events
| column         | type      | notes                          |
|----------------|-----------|--------------------------------|
| id             | bigserial | PK                             |
| github_id      | string    | unique — idempotency key       |
| repo_id        | string    | queryable repo identifier      |
| push_id        | bigint    | from payload                   |
| ref            | string    | e.g. refs/heads/main           |
| head           | string    | head commit SHA                |
| before         | string    | previous commit SHA            |
| raw_payload    | jsonb     | full event JSON                |
| actor_id       | bigint    | FK → actors                    |
| repository_id  | bigint    | FK → repositories              |
| created_at     | timestamp |                                |

### actors
| column       | type   | notes                       |
|--------------|--------|-----------------------------|
| id           | bigserial | PK                       |
| github_id    | integer | unique                     |
| login        | string |                             |
| display_name | string | from enrichment             |
| avatar_url   | string |                             |
| raw_payload  | jsonb  | full actor JSON             |

### repositories
| column       | type      | notes                       |
|--------------|-----------|-----------------------------|
| id           | bigserial | PK                          |
| github_id    | integer   | unique                      |
| name         | string    |                             |
| full_name    | string    |                             |
| description  | text      |                             |
| language     | string    |                             |
| raw_payload  | jsonb     | full repo JSON              |

---

## Task Breakdown

Work through these in order. Each task is self-contained and deliverable.

### Phase 1 — Scaffolding
- [ ] **T1** Rails new (API-only), add gems: `pg`, `sidekiq` (or `solid_queue`), `faraday`, `rspec-rails`
- [ ] **T2** Write `Dockerfile` + `docker-compose.yml` (app, db, optional worker)
- [ ] **T3** Configure `database.yml` for Docker Compose env vars
- [ ] **T4** Verify `docker compose up --build` starts cleanly

### Phase 2 — Story 1: Ingest Push Events
- [ ] **T5** Write migration for `push_events`; run `db:migrate`
- [ ] **T6** Implement `GithubClient` — wraps Faraday, respects `X-RateLimit-*` headers, honors `Retry-After`
- [ ] **T7** Implement `EventIngestor` — fetches `/events`, filters `PushEvent`, upserts by `github_id`
- [ ] **T8** Write `bin/ingest` script; wire into `docker-compose.yml` as `ingest` service

### Phase 3 — Story 2: Structured Persistence
- [ ] **T9** Map `push_payload` fields → structured columns in `PushEvent` model
- [ ] **T10** Ensure `raw_payload` is always stored as-is (jsonb)
- [ ] **T11** Add DB indexes on `github_id`, `repo_id`, `ref`

### Phase 4 — Story 3: Enrichment
- [ ] **T12** Write migrations for `actors` and `repositories`
- [ ] **T13** Implement `EventEnricher` — fetches actor URL + repo URL from payload
- [ ] **T14** Upsert actors and repositories (avoid re-fetching if `github_id` already exists)
- [ ] **T15** Associate `push_events` → `actor` and `repository` via FKs

### Phase 5 — Story 4: Observability
- [ ] **T16** Configure structured logger (tagged, JSON-ish) to stdout
- [ ] **T17** Add log statements: start/stop ingestion, events found, skipped duplicates, enrichment calls, rate-limit waits, errors with backtraces
- [ ] **T18** Handle HTTP errors + malformed JSON gracefully (rescue, log, continue — no crash)

### Phase 6 — Docs & Submission
- [ ] **T19** Write `DESIGN_BRIEF.md` (problem understanding, architecture, tradeoffs, rate-limit strategy, what was left out)
- [ ] **T20** Write `README.md` (start, ingest, test, verify — with expected log output)
- [ ] **T21** Add `.env.example` and verify clean-checkout run

### Phase 7 — Optional Extensions (pick ≥ 1 for senior signal)
- [ ] **EXT-A** Rate limiting & fan-out: queue enrichment jobs, respect secondary rate limits
- [ ] **EXT-B** Idempotency: `find_or_create`, ETag/`If-None-Match` caching on `/events`
- [ ] **EXT-C** Object storage: store raw event JSON or avatars in S3-compatible store (e.g. MinIO in Compose)
- [ ] **EXT-D** Tests: unit tests for `GithubClient`, `EventIngestor`, `EventEnricher`; VCR or WebMock fixtures

---

## Key Design Decisions (pre-decided)

| Decision | Choice | Reason |
|---|---|---|
| Background processing | Inline (first pass), optionally Sidekiq | Keeps setup minimal; job queue is EXT-A |
| Rate limit strategy | Check `X-RateLimit-Remaining`, sleep until `X-RateLimit-Reset` if near zero | Predictable, no wasted retries |
| Idempotency | Upsert on `github_id` | Safe to re-run ingestion at any time |
| Enrichment dedup | `find_or_create_by(github_id:)` | Avoids re-fetching known actors/repos |
| Raw payload | Always persist full JSON as jsonb | Audit trail, schema-free fallback |

---

## Guiding Principles for This Build

- Commit after each completed task (small, focused commits)
- Working beats perfect — get each story green before extending
- Every external API call goes through `GithubClient` (single place to handle errors/rate limits)
- No auth token — stay within 60 req/hour unauthenticated limit gracefully

---

## Principal Engineer Training Notes

After each task, think through these questions — they are the kinds of things you'll be asked in the interview:

| Question | Why it matters for PE |
|---|---|
| Why a service object instead of putting logic in the model? | Shows understanding of separation of concerns and testability |
| How does this hold up at 10x event volume? | PE thinks about scale proactively |
| What breaks first when GitHub is slow? | Resilience thinking — timeouts, circuit breakers |
| How would you hand this codebase to a junior engineer? | Mentorship signal — naming, structure, comments |
| What did you intentionally NOT build and why? | Prioritization judgment — PE doesn't gold-plate |
| How would you add a second event source later? | Extensibility thinking without over-engineering now |

You will be coached on all of these as we build each task.

---

## Job Description — Principal Engineer (Ruby) at StrongMind

### Core Responsibilities
- Define and evolve architecture, service boundaries, integration patterns
- Lead technical direction for complex cross-team initiatives
- Partner with PMs to shape ambiguous ideas into shippable plans
- Hands-on Ruby/Rails: critical paths, refactors, integrations, performance
- Mentor engineers, influence technical decisions across teams
- Architecture reviews, org-wide technical standards

### Required Skills
- Deep Ruby on Rails: internals, performance, background jobs, data modeling, secure coding
- Full-stack: HTML, CSS, JavaScript + React/Vue or similar
- Complex architecture: monolith, modular monolith, service-oriented
- Strong API & integration design (RESTful, external systems)
- Advanced relational DB: schema design, indexing, query optimization, large-scale migrations
- Cloud + DevOps: AWS/GCP/Azure, CI/CD, containerization
- Remote technical leadership, mentoring, cross-team influence

### Bonus Skills
- AI/LLM systems, Observability tooling (Datadog, New Relic, OpenTelemetry)
- IaC/orchestration: Kubernetes, Terraform, Helm
- EdTech / LMS / SIS integrations
- Compliance/security-sensitive domains

---

## Assessment Acceptance Criteria

### Story 1 — Ingest Push Events
- Fetch from https://api.github.com/events
- Only PushEvent items processed
- Each event persisted durably with unique identifier
- Ingestion repeatable or continuous

### Story 2 — Structured Persistence
- Raw payload retained (jsonb)
- Queryable without JSON parsing: repo identifier, push_id, ref, head, before
- Data modeling documented

### Story 3 — Enrich Push Events
- Actor + repo data fetched from URLs in payload
- Enriched data persisted durably
- No unnecessary repeated fetches

### Story 4 — Observability
- Logs: ingestion behavior, successes, failures + retries
- Malformed data handled gracefully
- No crash-loops on transient failures

### Optional Extensions (≥1 expected for senior signal)
- EXT-A: Rate limiting & fan-out control
- EXT-B: Idempotency & restart safety
- EXT-C: Object storage (avatars/raw events)
- EXT-D: Testing strategy (unit + integration)

### Submission
- Email: recruiter@strongmind.com
- Subject: "Full Stack Developer Candidate - Your Name"
- Include: public GitHub repo URL

### Reviewer Commands (must work from clean checkout)
- `docker compose up --build`
- `docker compose run --rm ingest`
- `docker compose run --rm test`

---

## Preferences & Rules
- Never add Co-Authored-By to git commits — commits are mine only
- Never commit `.claude/settings.local.json`
- Only commit project code — not tooling/config notes
- Explain every architectural decision before writing code (PE coaching mode)
