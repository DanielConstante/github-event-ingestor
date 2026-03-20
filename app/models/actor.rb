class Actor < ApplicationRecord
  has_many :push_events

  validates :github_id,   presence: true, uniqueness: true
  validates :login,       presence: true
  validates :raw_payload, presence: true
end
