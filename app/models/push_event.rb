class PushEvent < ApplicationRecord
  belongs_to :actor,      optional: true
  belongs_to :repository, optional: true

  validates :github_id,   presence: true, uniqueness: true
  validates :repo_id,     presence: true
  validates :push_id,     presence: true
  validates :ref,         presence: true
  validates :head,        presence: true
  validates :before,      presence: true
  validates :raw_payload, presence: true
end
