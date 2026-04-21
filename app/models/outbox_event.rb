class OutboxEvent < ApplicationRecord
  RETRY_INTERVALS = [ 1.minute, 3.minutes, 5.minutes, 30.minutes, 1.hour ].freeze
  MAX_RETRIES = RETRY_INTERVALS.size

  INFRASTRUCTURE_RETRY_INTERVALS = [ 1.minute, 5.minutes, 15.minutes, 1.hour, 6.hours ].freeze
  MAX_INFRASTRUCTURE_RETRIES = INFRASTRUCTURE_RETRY_INTERVALS.size

  enum :status, { pending: 0, published: 1, failed: 2, processing: 3 }, prefix: :status
  enum :failure_reason, { business: "business", infrastructure: "infrastructure" }, prefix: true

  validates :event_type, presence: true
  validates :payload, presence: true

  scope :publishable, -> {
    where(status: :pending)
      .where("retry_after IS NULL OR retry_after <= ?", Time.current)
      .where("infrastructure_retry_after IS NULL OR infrastructure_retry_after <= ?", Time.current)
      .order(created_at: :asc)
  }
end
