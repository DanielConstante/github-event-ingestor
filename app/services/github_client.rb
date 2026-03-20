class GithubClient
  EVENTS_URL    = "https://api.github.com/events"
  RATE_LIMIT_BUFFER = 5  # extra seconds to wait after reset, avoids edge-case races

  # Raised when GitHub signals we have exhausted our request quota.
  # Callers can rescue this specifically and decide whether to retry or abort.
  class RateLimitError < StandardError
    attr_reader :retry_after

    def initialize(retry_after:)
      @retry_after = retry_after
      super("GitHub rate limit reached. Retry after #{retry_after} seconds.")
    end
  end

  # Raised for unexpected HTTP responses (4xx/5xx other than rate limit).
  class ApiError < StandardError
    attr_reader :status

    def initialize(status:, body: nil)
      @status = status
      super("GitHub API error: HTTP #{status} — #{body}")
    end
  end

  def initialize(logger: Rails.logger)
    @logger = logger
  end

  # Fetches any GitHub API URL and returns parsed JSON.
  # Used by EventEnricher to retrieve actor and repository details.
  def fetch(url)
    @logger.info("[GithubClient] Fetching #{url}")

    response = connection.get(url) do |req|
      req.headers["Accept"]              = "application/vnd.github+json"
      req.headers["X-GitHub-Api-Version"] = "2022-11-28"
    end

    handle_rate_limit_headers(response)
    handle_error_response(response)
    parse_body(response.body)
  rescue Faraday::TimeoutError, Faraday::ConnectionFailed => e
    @logger.error("[GithubClient] Network error fetching #{url}: #{e.message}")
    raise
  end

  # Fetches the public events feed.
  # Supports conditional requests via ETag — if the feed hasn't changed,
  # GitHub returns 304 Not Modified which does NOT count against the rate limit.
  #
  # Returns a result hash:
  #   { events: [...], etag: "abc123", not_modified: false }  — new data
  #   { events: [],    etag: "abc123", not_modified: true  }  — feed unchanged
  def fetch_events(etag: nil)
    @logger.info("[GithubClient] Fetching #{EVENTS_URL}#{etag ? ' (conditional)' : ''}")

    response = connection.get(EVENTS_URL) do |req|
      req.headers["Accept"]               = "application/vnd.github+json"
      req.headers["X-GitHub-Api-Version"] = "2022-11-28"
      req.headers["If-None-Match"]        = etag if etag.present?
    end

    # 304 = feed unchanged since last request — free request, no quota used
    if response.status == 304
      @logger.info("[GithubClient] 304 Not Modified — feed unchanged, no quota used")
      return { events: [], etag: etag, not_modified: true }
    end

    handle_rate_limit_headers(response)
    handle_error_response(response)

    events       = parse_body(response.body)
    response_etag = response.headers["etag"]
    @logger.info("[GithubClient] Received #{events.size} events (etag: #{response_etag})")

    { events: events, etag: response_etag, not_modified: false }
  rescue Faraday::TimeoutError, Faraday::ConnectionFailed => e
    @logger.error("[GithubClient] Network error: #{e.message}")
    raise
  end

  private

  def connection
    @connection ||= Faraday.new do |f|
      f.options.timeout      = 10
      f.options.open_timeout = 5
      f.response :logger, @logger, headers: false, bodies: false do |fmt|
        fmt.filter(/Authorization/, "[FILTERED]")
      end
      f.adapter Faraday.default_adapter
    end
  end

  # Proactive rate limit check — sleep before we get cut off, not after.
  # GitHub returns X-RateLimit-Remaining and X-RateLimit-Reset (Unix timestamp).
  def handle_rate_limit_headers(response)
    remaining = response.headers["x-ratelimit-remaining"].to_i
    reset_at  = response.headers["x-ratelimit-reset"].to_i

    return unless reset_at > 0

    if remaining <= 1
      wait = [reset_at - Time.now.to_i + RATE_LIMIT_BUFFER, 0].max
      @logger.warn("[GithubClient] Rate limit near zero (#{remaining} remaining). Sleeping #{wait}s until reset.")
      raise RateLimitError.new(retry_after: wait)
    end

    @logger.debug("[GithubClient] Rate limit: #{remaining} requests remaining, resets at #{Time.at(reset_at)}")
  end

  def handle_error_response(response)
    return if response.status == 200

    # 429 = secondary rate limit — GitHub sends Retry-After header
    if response.status == 429
      wait = response.headers["retry-after"].to_i + RATE_LIMIT_BUFFER
      @logger.warn("[GithubClient] HTTP 429 — secondary rate limit. Retry-After: #{wait}s")
      raise RateLimitError.new(retry_after: wait)
    end

    # 403 can also indicate rate limit exhaustion
    if response.status == 403 && response.body.to_s.include?("rate limit")
      reset_at = response.headers["x-ratelimit-reset"].to_i
      wait = [reset_at - Time.now.to_i + RATE_LIMIT_BUFFER, RATE_LIMIT_BUFFER].max
      @logger.warn("[GithubClient] HTTP 403 — rate limit exceeded. Sleeping #{wait}s.")
      raise RateLimitError.new(retry_after: wait)
    end

    @logger.error("[GithubClient] Unexpected HTTP #{response.status}: #{response.body.to_s.truncate(200)}")
    raise ApiError.new(status: response.status, body: response.body.to_s.truncate(200))
  end

  def parse_body(body)
    JSON.parse(body)
  rescue JSON::ParserError => e
    @logger.error("[GithubClient] Failed to parse response body: #{e.message}")
    raise ApiError.new(status: :parse_error, body: e.message)
  end
end
