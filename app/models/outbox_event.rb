class OutboxEvent < ApplicationRecord
  RETRY_INTERVALS = [ 1.minute, 3.minutes, 5.minutes, 30.minutes, 1.hour ].freeze
  MAX_RETRIES = RETRY_INTERVALS.size

  enum :status, { pending: 0, published: 1, failed: 2 }

  validates :event_type, :payload, presence: true

  scope :publishable, -> {
    where(status: :pending)
      .where("retry_after IS NULL OR retry_after <= ?", Time.current)
      .order(created_at: :asc)
  }
end
