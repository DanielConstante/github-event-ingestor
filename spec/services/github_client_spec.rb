require "rails_helper"

RSpec.describe GithubClient do
  subject(:client) { described_class.new(logger: Logger.new(nil)) }

  let(:events_url)    { GithubClient::EVENTS_URL }
  let(:sample_events) { [{ "id" => "1", "type" => "PushEvent" }] }
  let(:default_headers) do
    {
      "Content-Type"          => "application/json",
      "X-RateLimit-Remaining" => "50",
      "X-RateLimit-Reset"     => (Time.now + 3600).to_i.to_s,
      "ETag"                  => '"abc123"'
    }
  end

  describe "#fetch_events" do
    context "when response is successful" do
      before do
        stub_request(:get, events_url).to_return(
          status: 200, body: sample_events.to_json, headers: default_headers
        )
      end

      it "returns events in the result hash" do
        expect(client.fetch_events[:events]).to eq(sample_events)
      end

      it "returns the etag from the response" do
        expect(client.fetch_events[:etag]).to eq('"abc123"')
      end

      it "returns not_modified: false" do
        expect(client.fetch_events[:not_modified]).to be false
      end
    end

    context "when sending a matching ETag (304 Not Modified)" do
      before do
        stub_request(:get, events_url)
          .with(headers: { "If-None-Match" => '"abc123"' })
          .to_return(status: 304, body: "", headers: {})
      end

      it "returns not_modified: true" do
        expect(client.fetch_events(etag: '"abc123"')[:not_modified]).to be true
      end

      it "returns empty events array" do
        expect(client.fetch_events(etag: '"abc123"')[:events]).to be_empty
      end
    end

    context "when rate limit is exhausted (remaining = 0)" do
      before do
        stub_request(:get, events_url).to_return(
          status: 200,
          body: sample_events.to_json,
          headers: { "X-RateLimit-Remaining" => "0", "X-RateLimit-Reset" => (Time.now + 60).to_i.to_s }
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
          status: 429, body: "secondary rate limit", headers: { "Retry-After" => "30" }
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
          status: 200, body: "not json", headers: default_headers
        )
      end

      it "raises ApiError" do
        expect { client.fetch_events }.to raise_error(GithubClient::ApiError)
      end
    end

    context "when a network error occurs" do
      before { stub_request(:get, events_url).to_raise(Faraday::TimeoutError) }

      it "re-raises the network error" do
        expect { client.fetch_events }.to raise_error(Faraday::TimeoutError)
      end
    end
  end

  describe "#fetch" do
    let(:resource_url) { "https://api.github.com/users/octocat" }
    let(:user_payload) { { "id" => 1, "login" => "octocat" } }

    context "when response is successful" do
      before do
        stub_request(:get, resource_url).to_return(
          status: 200, body: user_payload.to_json, headers: default_headers
        )
      end

      it "returns parsed JSON" do
        expect(client.fetch(resource_url)).to eq(user_payload)
      end
    end

    context "when the resource returns an error" do
      before do
        stub_request(:get, resource_url).to_return(status: 404, body: "Not Found")
      end

      it "raises ApiError" do
        expect { client.fetch(resource_url) }.to raise_error(GithubClient::ApiError) do |e|
          expect(e.status).to eq(404)
        end
      end
    end

    context "when a network error occurs" do
      before { stub_request(:get, resource_url).to_raise(Faraday::ConnectionFailed.new("connection refused")) }

      it "re-raises the network error" do
        expect { client.fetch(resource_url) }.to raise_error(Faraday::ConnectionFailed)
      end
    end
  end
end
