require "rails_helper"

RSpec.describe GithubClient do
  subject(:client) { described_class.new(logger: Logger.new(nil)) }

  let(:events_url) { GithubClient::EVENTS_URL }
  let(:sample_events) { [{ "id" => "1", "type" => "PushEvent" }] }

  describe "#fetch_events" do
    context "when response is successful" do
      before do
        stub_request(:get, events_url).to_return(
          status: 200,
          body: sample_events.to_json,
          headers: {
            "Content-Type"          => "application/json",
            "X-RateLimit-Remaining" => "50",
            "X-RateLimit-Reset"     => (Time.now + 3600).to_i.to_s
          }
        )
      end

      it "returns parsed events" do
        expect(client.fetch_events).to eq(sample_events)
      end
    end

    context "when rate limit is exhausted (remaining = 0)" do
      before do
        stub_request(:get, events_url).to_return(
          status: 200,
          body: sample_events.to_json,
          headers: {
            "X-RateLimit-Remaining" => "0",
            "X-RateLimit-Reset"     => (Time.now + 60).to_i.to_s
          }
        )
      end

      it "raises RateLimitError" do
        expect { client.fetch_events }.to raise_error(GithubClient::RateLimitError)
      end

      it "includes retry_after in the error" do
        client.fetch_events
      rescue GithubClient::RateLimitError => e
        expect(e.retry_after).to be > 0
      end
    end

    context "when GitHub returns 429" do
      before do
        stub_request(:get, events_url).to_return(
          status: 429,
          body: "secondary rate limit",
          headers: { "Retry-After" => "30" }
        )
      end

      it "raises RateLimitError with retry_after" do
        expect { client.fetch_events }.to raise_error(GithubClient::RateLimitError) do |e|
          expect(e.retry_after).to be >= 30
        end
      end
    end

    context "when GitHub returns a non-rate-limit error" do
      before do
        stub_request(:get, events_url).to_return(status: 500, body: "Internal Server Error")
      end

      it "raises ApiError" do
        expect { client.fetch_events }.to raise_error(GithubClient::ApiError) do |e|
          expect(e.status).to eq(500)
        end
      end
    end

    context "when the response body is malformed JSON" do
      before do
        stub_request(:get, events_url).to_return(
          status: 200,
          body: "not json",
          headers: { "X-RateLimit-Remaining" => "50", "X-RateLimit-Reset" => (Time.now + 3600).to_i.to_s }
        )
      end

      it "raises ApiError" do
        expect { client.fetch_events }.to raise_error(GithubClient::ApiError)
      end
    end

    context "when a network error occurs" do
      before do
        stub_request(:get, events_url).to_raise(Faraday::TimeoutError)
      end

      it "re-raises the network error" do
        expect { client.fetch_events }.to raise_error(Faraday::TimeoutError)
      end
    end
  end
end
