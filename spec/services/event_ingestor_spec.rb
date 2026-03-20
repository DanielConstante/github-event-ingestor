require "rails_helper"

RSpec.describe EventIngestor do
  subject(:ingestor) { described_class.new(client: mock_client, logger: Logger.new(nil)) }

  let(:mock_client) { instance_double(GithubClient) }

  let(:push_event) do
    {
      "id"      => "abc123",
      "type"    => "PushEvent",
      "repo"    => { "id" => 1, "name" => "user/repo" },
      "payload" => {
        "push_id" => 999,
        "ref"     => "refs/heads/main",
        "head"    => "abc",
        "before"  => "def"
      },
      "created_at" => "2024-01-01T00:00:00Z"
    }
  end

  let(:non_push_event) { { "id" => "xyz999", "type" => "IssueEvent" } }

  # Helper to build the result hash GithubClient now returns
  def events_result(events, etag: "etag-123", not_modified: false)
    { events: events, etag: etag, not_modified: not_modified }
  end

  describe "#run" do
    context "when events include PushEvents" do
      before do
        allow(mock_client).to receive(:fetch_events)
          .and_return(events_result([push_event, non_push_event]))
      end

      it "persists only PushEvents" do
        expect { ingestor.run }.to change(PushEvent, :count).by(1)
      end

      it "ignores non-PushEvent types" do
        ingestor.run
        expect(PushEvent.find_by(github_id: "xyz999")).to be_nil
      end

      it "stores the etag in the cursor for next run" do
        ingestor.run
        expect(IngestionCursor.for("events_etag").value).to eq("etag-123")
      end
    end

    context "when GitHub returns 304 Not Modified" do
      before do
        allow(mock_client).to receive(:fetch_events)
          .and_return(events_result([], not_modified: true))
      end

      it "persists nothing" do
        expect { ingestor.run }.not_to change(PushEvent, :count)
      end

      it "does not raise" do
        expect { ingestor.run }.not_to raise_error
      end
    end

    context "when the same event is ingested twice" do
      before do
        allow(mock_client).to receive(:fetch_events)
          .and_return(events_result([push_event]))
      end

      it "does not create duplicate records" do
        ingestor.run
        expect { ingestor.run }.not_to change(PushEvent, :count)
      end
    end

    context "when rate limited" do
      before do
        call_count = 0
        allow(mock_client).to receive(:fetch_events) do |**|
          call_count += 1
          if call_count == 1
            raise GithubClient::RateLimitError.new(retry_after: 0)
          else
            events_result([push_event])
          end
        end
      end

      it "retries after sleeping and still persists events" do
        expect(ingestor).to receive(:sleep).with(0)
        expect { ingestor.run }.to change(PushEvent, :count).by(1)
      end
    end

    context "when GitHub API returns an error" do
      before do
        allow(mock_client).to receive(:fetch_events)
          .and_raise(GithubClient::ApiError.new(status: 500))
      end

      it "does not raise — logs and returns gracefully" do
        expect { ingestor.run }.not_to raise_error
      end

      it "does not persist any records" do
        expect { ingestor.run }.not_to change(PushEvent, :count)
      end
    end

    context "when a network error occurs" do
      before do
        allow(mock_client).to receive(:fetch_events).and_raise(Faraday::TimeoutError)
      end

      it "does not raise" do
        expect { ingestor.run }.not_to raise_error
      end
    end

    context "when no PushEvents are present" do
      before do
        allow(mock_client).to receive(:fetch_events)
          .and_return(events_result([non_push_event]))
      end

      it "persists nothing" do
        expect { ingestor.run }.not_to change(PushEvent, :count)
      end
    end
  end
end
