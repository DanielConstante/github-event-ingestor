class EventIngestor
  PUSH_EVENT_TYPE = "PushEvent"
  EVENTS_CURSOR   = "events_etag"

  def initialize(client: GithubClient.new, enricher: EventEnricher.new, logger: Rails.logger)
    @client   = client
    @enricher = enricher
    @logger   = logger
  end

  # Fetches the public events feed, filters PushEvents, and persists them.
  # Safe to call repeatedly — duplicate events are silently skipped via
  # the unique index on github_id (ON CONFLICT DO NOTHING).
  # Uses ETag caching — unchanged feeds return 304 and cost zero quota.
  def run
    @logger.info("[EventIngestor] Starting ingestion run")

    result = fetch_events
    return @logger.warn("[EventIngestor] Skipping run — could not fetch events") unless result
    return @logger.info("[EventIngestor] Feed unchanged (304) — no new events") if result[:not_modified]

    events = result[:events]
    push_events = filter_push_events(events)
    @logger.info("[EventIngestor] #{push_events.size} PushEvents out of #{events.size} total events")

    persist(push_events) if push_events.any?
    @enricher.enrich_pending
    @logger.info("[EventIngestor] Ingestion run complete")
  rescue => e
    @logger.error("[EventIngestor] Unexpected error: #{e.class} — #{e.message}")
    @logger.error(e.backtrace.first(5).join("\n"))
  end

  private

  def fetch_events
    cursor = IngestionCursor.for(EVENTS_CURSOR)
    result = @client.fetch_events(etag: cursor.value)
    cursor.update_value(result[:etag]) if result[:etag].present? && !result[:not_modified]
    result
  rescue GithubClient::RateLimitError => e
    @logger.warn("[EventIngestor] Rate limited — sleeping #{e.retry_after}s then retrying")
    sleep(e.retry_after)
    retry
  rescue GithubClient::ApiError => e
    @logger.error("[EventIngestor] GitHub API error — skipping run: #{e.message}")
    nil
  rescue Faraday::Error => e
    @logger.error("[EventIngestor] Network error — skipping run: #{e.message}")
    nil
  end

  def filter_push_events(events)
    events.select { |e| e["type"] == PUSH_EVENT_TYPE }
  end

  # Batch insert — single DB query for all events.
  # ON CONFLICT DO NOTHING means duplicates are skipped atomically.
  # RETURNING lets us count how many were actually new.
  def persist(push_events)
    attrs = push_events.filter_map { |e| map_attributes(e) }

    result   = PushEvent.insert_all(attrs, returning: [:github_id])
    inserted = result.rows.size
    skipped  = attrs.size - inserted

    @logger.info("[EventIngestor] Saved: #{inserted} new | Skipped: #{skipped} duplicate(s)")
  end

  def map_attributes(event)
    payload = event["payload"] || {}

    {
      github_id:    event["id"],
      repo_id:      event.dig("repo", "id")&.to_s || event.dig("repo", "name") || "unknown",
      push_id:      payload["push_id"].to_i,
      ref:          payload["ref"]    || "unknown",
      head:         payload["head"]   || "unknown",
      before:       payload["before"] || "unknown",
      raw_payload:  event,
      created_at:   parse_time(event["created_at"]),
      updated_at:   Time.current
    }
  rescue => e
    @logger.error("[EventIngestor] Failed to map event #{event['id']}: #{e.message}")
    nil
  end

  def parse_time(value)
    value ? Time.parse(value) : Time.current
  rescue ArgumentError
    Time.current
  end
end
