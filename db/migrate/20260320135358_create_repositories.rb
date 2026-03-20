class CreateRepositories < ActiveRecord::Migration[7.2]
  def change
    create_table :repositories do |t|
      # github_id is the dedup key — find_or_create_by uses this
      t.integer :github_id,   null: false

      t.string  :name,        null: false
      t.string  :full_name,   null: false

      # description and language may be nil (private/empty repos)
      t.text    :description
      t.string  :language

      # Full repo JSON retained for audit and future field extraction
      t.jsonb   :raw_payload, null: false

      t.timestamps
    end

    add_index :repositories, :github_id,  unique: true
    add_index :repositories, :full_name
    add_index :repositories, :language
  end
end
