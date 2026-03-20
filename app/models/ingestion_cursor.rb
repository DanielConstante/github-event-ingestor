class IngestionCursor < ApplicationRecord
  validates :key, presence: true, uniqueness: true

  # Returns the cursor for a given key, creating it if it doesn't exist.
  # Usage: IngestionCursor.for("events_etag")
  def self.for(key)
    find_or_create_by!(key: key.to_s)
  end

  def update_value(new_value)
    update!(value: new_value)
  end
end
