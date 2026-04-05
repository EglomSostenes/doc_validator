class OutboxEvent < ApplicationRecord
  enum :status, { pending: 0, published: 1, failed: 2 }

  validates :event_type, :payload, presence: true

  scope :publishable, -> { where(status: :pending).order(created_at: :asc) }
end
