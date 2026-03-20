require "rails_helper"

RSpec.describe EventEnricher do
  subject(:enricher) { described_class.new(client: mock_client, logger: Logger.new(nil)) }

  let(:mock_client) { instance_double(GithubClient) }

  let(:actor_payload) do
    { "id" => 1, "login" => "octocat", "name" => "The Octocat", "avatar_url" => "https://example.com/avatar.png" }
  end

  let(:repo_payload) do
    { "id" => 100, "name" => "Hello-World", "full_name" => "octocat/Hello-World",
      "description" => "My first repo", "language" => "Ruby" }
  end

  let(:push_event) do
    PushEvent.create!(
      github_id:   "evt1",
      repo_id:     "100",
      push_id:     999,
      ref:         "refs/heads/main",
      head:        "abc",
      before:      "def",
      raw_payload: {
        "actor" => { "id" => 1, "login" => "octocat", "url" => "https://api.github.com/users/octocat" },
        "repo"  => { "id" => 100, "name" => "Hello-World", "url" => "https://api.github.com/repos/octocat/Hello-World" }
      }
    )
  end

  describe "#enrich" do
    context "when actor and repo are new" do
      before do
        allow(mock_client).to receive(:fetch)
          .with("https://api.github.com/users/octocat").and_return(actor_payload)
        allow(mock_client).to receive(:fetch)
          .with("https://api.github.com/repos/octocat/Hello-World").and_return(repo_payload)
      end

      it "creates an Actor record" do
        expect { enricher.enrich(push_event) }.to change(Actor, :count).by(1)
      end

      it "creates a Repository record" do
        expect { enricher.enrich(push_event) }.to change(Repository, :count).by(1)
      end

      it "associates actor and repository with the push_event" do
        enricher.enrich(push_event)
        push_event.reload
        expect(push_event.actor).to be_present
        expect(push_event.repository).to be_present
      end
    end

    context "when actor already exists in DB" do
      before do
        Actor.create!(github_id: 1, login: "octocat", raw_payload: actor_payload)
        allow(mock_client).to receive(:fetch)
          .with("https://api.github.com/repos/octocat/Hello-World").and_return(repo_payload)
      end

      it "does not make an API call for the actor" do
        expect(mock_client).not_to receive(:fetch).with("https://api.github.com/users/octocat")
        enricher.enrich(push_event)
      end

      it "reuses the existing actor record" do
        expect { enricher.enrich(push_event) }.not_to change(Actor, :count)
      end
    end

    context "when actor API call fails" do
      before do
        allow(mock_client).to receive(:fetch)
          .with("https://api.github.com/users/octocat")
          .and_raise(GithubClient::ApiError.new(status: 404))
        allow(mock_client).to receive(:fetch)
          .with("https://api.github.com/repos/octocat/Hello-World").and_return(repo_payload)
      end

      it "does not raise" do
        expect { enricher.enrich(push_event) }.not_to raise_error
      end

      it "still associates the repository" do
        enricher.enrich(push_event)
        expect(push_event.reload.repository).to be_present
      end
    end
  end

  describe "#enrich_pending" do
    context "when events have no associations" do
      before do
        push_event
        allow(mock_client).to receive(:fetch)
          .with("https://api.github.com/users/octocat").and_return(actor_payload)
        allow(mock_client).to receive(:fetch)
          .with("https://api.github.com/repos/octocat/Hello-World").and_return(repo_payload)
      end

      it "enriches all pending events" do
        enricher.enrich_pending
        expect(push_event.reload.actor).to be_present
        expect(push_event.reload.repository).to be_present
      end
    end

    context "when all events are already enriched" do
      before do
        actor = Actor.create!(github_id: 1, login: "octocat", raw_payload: actor_payload)
        repo  = Repository.create!(github_id: 100, name: "Hello-World",
                                   full_name: "octocat/Hello-World", raw_payload: repo_payload)
        push_event.update_columns(actor_id: actor.id, repository_id: repo.id)
      end

      it "makes no API calls" do
        expect(mock_client).not_to receive(:fetch)
        enricher.enrich_pending
      end
    end
  end
end
