class EventEnricher
  def initialize(client: GithubClient.new, logger: Rails.logger)
    @client = client
    @logger = logger
  end

  # Enriches all push_events that are missing actor or repository associations.
  # Safe to call repeatedly — already-enriched events are skipped.
  def enrich_pending
    pending = PushEvent.where(actor_id: nil).or(PushEvent.where(repository_id: nil))
    count   = pending.count

    if count.zero?
      @logger.info("[EventEnricher] No events pending enrichment")
      return
    end

    @logger.info("[EventEnricher] Enriching #{count} event(s)")
    pending.find_each { |event| enrich(event) }
    @logger.info("[EventEnricher] Enrichment complete")
  end

  # Enriches a single PushEvent with actor and repository data.
  # Failures are logged but do not raise — the push_event remains saved.
  def enrich(push_event)
    payload = push_event.raw_payload

    actor = resolve_actor(payload)
    repo  = resolve_repository(payload)

    push_event.update_columns(
      actor_id:      actor&.id,
      repository_id: repo&.id
    )

    @logger.debug("[EventEnricher] Enriched event #{push_event.github_id} " \
                  "actor=#{actor&.login} repo=#{repo&.full_name}")
  rescue => e
    @logger.error("[EventEnricher] Failed to enrich event #{push_event.github_id}: #{e.message}")
  end

  private

  # Returns an Actor record — from DB if known, from API if new.
  def resolve_actor(payload)
    actor_data = payload["actor"] || {}
    github_id  = actor_data["id"]
    return nil unless github_id

    Actor.find_by(github_id: github_id) || fetch_and_create_actor(actor_data)
  end

  # Returns a Repository record — from DB if known, from API if new.
  def resolve_repository(payload)
    repo_data = payload["repo"] || {}
    github_id = repo_data["id"]
    return nil unless github_id

    Repository.find_by(github_id: github_id) || fetch_and_create_repository(repo_data)
  end

  def fetch_and_create_actor(actor_data)
    url = actor_data["url"]
    return nil unless url

    data = fetch_with_rate_limit_handling(url)
    return nil unless data

    Actor.create!(
      github_id:    data["id"],
      login:        data["login"],
      display_name: data["name"],
      avatar_url:   data["avatar_url"],
      raw_payload:  data
    )
  rescue ActiveRecord::RecordNotUnique
    # Race condition: another process created this actor between our find and create.
    # Safe to find and return the existing record.
    Actor.find_by!(github_id: data["id"])
  rescue => e
    @logger.error("[EventEnricher] Failed to create actor #{actor_data['login']}: #{e.message}")
    nil
  end

  def fetch_and_create_repository(repo_data)
    url = repo_data["url"]
    return nil unless url

    data = fetch_with_rate_limit_handling(url)
    return nil unless data

    Repository.create!(
      github_id:   data["id"],
      name:        data["name"],
      full_name:   data["full_name"],
      description: data["description"],
      language:    data["language"],
      raw_payload: data
    )
  rescue ActiveRecord::RecordNotUnique
    Repository.find_by!(github_id: data["id"])
  rescue => e
    @logger.error("[EventEnricher] Failed to create repository #{repo_data['name']}: #{e.message}")
    nil
  end

  def fetch_with_rate_limit_handling(url)
    @client.fetch(url)
  rescue GithubClient::RateLimitError => e
    @logger.warn("[EventEnricher] Rate limited — sleeping #{e.retry_after}s then retrying")
    sleep(e.retry_after)
    retry
  rescue GithubClient::ApiError => e
    @logger.error("[EventEnricher] API error fetching #{url}: #{e.message}")
    nil
  rescue Faraday::Error => e
    @logger.error("[EventEnricher] Network error fetching #{url}: #{e.message}")
    nil
  end
end
