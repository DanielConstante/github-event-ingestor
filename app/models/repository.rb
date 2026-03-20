class Repository < ApplicationRecord
  has_many :push_events

  validates :github_id,   presence: true, uniqueness: true
  validates :name,        presence: true
  validates :full_name,   presence: true
  validates :raw_payload, presence: true
end
