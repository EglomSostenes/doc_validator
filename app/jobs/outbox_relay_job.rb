class OutboxRelayJob < ApplicationJob
  queue_as :events

  def perform
    OutboxEvent.publishable.each do |event|
      EventPublisher.publish(event)
      event.update!(status: :published, published_at: Time.current)
    rescue => e
      next_retry_count = event.retry_count + 1

      if next_retry_count >= OutboxEvent::MAX_RETRIES
        event.update!(status: :failed, retry_count: next_retry_count)
        Rails.logger.error("[OutboxRelayJob] Evento #{event.id} esgotou tentativas: #{e.message}")
      else
        interval = OutboxEvent::RETRY_INTERVALS[next_retry_count]
        event.update!(status: :pending, retry_count: next_retry_count, retry_after: interval.from_now)
        Rails.logger.error("[OutboxRelayJob] Evento #{event.id} falhou (tentativa #{next_retry_count}/#{OutboxEvent::MAX_RETRIES}), próxima em #{interval / 60} min: #{e.message}")
      end
    end
  end
end
