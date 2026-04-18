class OutboxRelayJob < ApplicationJob
  queue_as :events

  BATCH_SIZE = 100

  def perform
    OutboxEvent.publishable
              .limit(BATCH_SIZE)
              .lock("FOR UPDATE SKIP LOCKED")
              .each do |event|
      ActiveRecord::Base.transaction do
        event.lock!  # re-adquire o lock no contexto desta transação
        EventPublisher.publish(event)
        event.update!(status: :published, published_at: Time.current)
      end
    rescue => e
      handle_failure(event, e)
    end
  end

  private

  def handle_failure(event, error)
    next_retry_count = event.retry_count + 1

    if next_retry_count >= OutboxEvent::MAX_RETRIES
      event.update!(status: :failed, retry_count: next_retry_count)
      Rails.logger.error("[OutboxRelayJob] Evento #{event.id} esgotou tentativas: #{error.message}")
    else
      interval = OutboxEvent::RETRY_INTERVALS[next_retry_count]
      event.update!(
        status: :pending,
        retry_count: next_retry_count,
        retry_after: interval.from_now
      )
      Rails.logger.warn("[OutboxRelayJob] Evento #{event.id} falhou (tentativa #{next_retry_count}/#{OutboxEvent::MAX_RETRIES}), próxima em #{interval / 60} min: #{error.message}")
    end
  end
end
