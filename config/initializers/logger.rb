# Custom log formatter for clean, operator-friendly output.
#
# Output format:
#   2024-01-01T12:00:00.000Z INFO  [EventIngestor] Starting ingestion run
#   2024-01-01T12:00:00.000Z WARN  [GithubClient] Rate limit near zero (1 remaining)
#   2024-01-01T12:00:00.000Z ERROR [EventEnricher] Failed to enrich event abc123
#
# This format works well with `docker compose logs -f` and is grep-friendly:
#   docker compose logs -f | grep "\[GithubClient\]"
#   docker compose logs -f | grep "ERROR"

module IngestLogger
  class Formatter < ::Logger::Formatter
    def call(severity, time, _progname, msg)
      timestamp = time.utc.strftime("%Y-%m-%dT%H:%M:%S.%3NZ")
      level     = severity.ljust(5)
      message   = msg.is_a?(Exception) ? "#{msg.message}\n#{msg.backtrace&.first(3)&.join("\n")}" : msg.to_s
      "#{timestamp} #{level} #{message}\n"
    end
  end
end

Rails.application.config.after_initialize do
  Rails.logger.formatter = IngestLogger::Formatter.new
end
