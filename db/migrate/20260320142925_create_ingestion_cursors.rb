class CreateIngestionCursors < ActiveRecord::Migration[7.2]
  def change
    create_table :ingestion_cursors do |t|
      # key identifies what this cursor tracks (e.g. "events_etag")
      t.string :key,   null: false
      # value stores the ETag string returned by GitHub
      t.string :value, null: true

      t.timestamps
    end
    add_index :ingestion_cursors, :key, unique: true
  end
end
