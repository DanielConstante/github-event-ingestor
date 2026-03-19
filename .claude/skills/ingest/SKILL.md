# /ingest

Run the GitHub Push Event ingestion pipeline locally (outside Docker).

## Steps
1. Check that `DATABASE_URL` is set or PostgreSQL is running locally
2. Run: `bundle exec ruby bin/ingest`
3. Watch stdout for log output — look for lines tagged `[Ingest]`
4. Query the database to verify records:
   ```sql
   SELECT id, github_id, ref, head, created_at FROM push_events ORDER BY created_at DESC LIMIT 10;
   ```

## Expected output
```
[Ingest] Starting GitHub Push Event ingestion
[Ingest] Fetched 30 events from GitHub API
[Ingest] Processed 8 PushEvents (22 skipped — not PushEvent type)
[Ingest] Ingestion complete
```

## Troubleshooting
- `PG::ConnectionBad` → PostgreSQL not running or DATABASE_URL wrong
- `Net::OpenTimeout` → GitHub API unreachable, check network
- `RateLimitError` → sleeping until reset, wait and re-run
