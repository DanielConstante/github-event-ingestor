class CreatePushEvents < ActiveRecord::Migration[7.2]
  def change
    create_table :push_events do |t|
      # External identity — unique constraint is our idempotency guarantee
      t.string :github_id, null: false

      # Structured queryable fields — no JSON parsing needed for analysis
      t.string :repo_id,  null: false
      t.bigint :push_id,  null: false
      t.string :ref,      null: false
      t.string :head,     null: false
      t.string :before,   null: false

      # Full event retained for audit and schema-free fallback
      t.jsonb :raw_payload, null: false

      # FK columns added in enrichment migrations (T12/T15)
      t.bigint :actor_id
      t.bigint :repository_id

      t.timestamps
    end

    # Primary lookup — also enforces idempotency at DB level
    add_index :push_events, :github_id, unique: true

    # Query patterns expected by analysts
    add_index :push_events, :repo_id
    add_index :push_events, :ref
    add_index :push_events, :created_at
  end
end
