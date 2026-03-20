class CreateActors < ActiveRecord::Migration[7.2]
  def change
    create_table :actors do |t|
      # github_id is the dedup key — find_or_create_by uses this
      t.integer :github_id,    null: false

      # login is the primary human-readable identifier (@username)
      t.string  :login,        null: false

      # display_name and avatar_url come from enrichment (may be nil initially)
      t.string  :display_name
      t.string  :avatar_url

      # Full actor JSON retained for audit and future field extraction
      t.jsonb   :raw_payload,  null: false

      t.timestamps
    end

    add_index :actors, :github_id, unique: true
    add_index :actors, :login
  end
end
