class OutboxRelayJob < ApplicationJob
  queue_as :events

  BATCH_SIZE = 100

  def perform
    RabbitMQHealth.check!

    OutboxEvent.publishable
               .limit(BATCH_SIZE)
               .lock("FOR UPDATE SKIP LOCKED")
               .each do |event|
      ActiveRecord::Base.transaction do
        event.lock!
        EventPublisher.publish(event)
        event.update!(status: :published, published_at: Time.current)
      end
    rescue => e
      handle_failure(event, e)
    end
  rescue RabbitMQHealth::InfrastructureNotReady => e
  Rails.logger.error("[OutboxRelayJob] Infraestrutura indisponível, aplicando retry em eventos pendentes: #{e.message}")

    OutboxEvent.publishable
              .limit(BATCH_SIZE)
              .each do |event|
      handle_infrastructure_failure(event, e)
    end
  end

  private

  def handle_failure(event, error)
    if error.is_a?(EventPublisher::InfrastructureError)
      handle_infrastructure_failure(event, error)
    else
      handle_business_failure(event, error)
    end
  end

  def handle_infrastructure_failure(event, error)
    next_retry_count = event.infrastructure_retry_count + 1

    if next_retry_count >= OutboxEvent::MAX_INFRASTRUCTURE_RETRIES
      event.update!(
        status:                     :failed,
        infrastructure_retry_count: next_retry_count,
        failure_reason:             :infrastructure
      )
      Rails.logger.error("[OutboxRelayJob] Evento #{event.id} esgotou tentativas de infra: #{error.message}")
    else
      interval = OutboxEvent::INFRASTRUCTURE_RETRY_INTERVALS[next_retry_count - 1]
      event.update!(
        status:                     :pending,
        infrastructure_retry_count: next_retry_count,
        infrastructure_retry_after: interval.from_now,
        failure_reason:             :infrastructure
      )
      Rails.logger.warn("[OutboxRelayJob] Evento #{event.id} falhou por infra (tentativa #{next_retry_count}/#{OutboxEvent::MAX_INFRASTRUCTURE_RETRIES}), próxima em #{interval / 60} min: #{error.message}")
    end
  end

  def handle_business_failure(event, error)
    next_retry_count = event.retry_count + 1

    if next_retry_count >= OutboxEvent::MAX_RETRIES
      event.update!(
        status:         :failed,
        retry_count:    next_retry_count,
        failure_reason: :business
      )
      Rails.logger.error("[OutboxRelayJob] Evento #{event.id} esgotou tentativas de negócio: #{error.message}")
    else
      interval = OutboxEvent::RETRY_INTERVALS[next_retry_count - 1]
      event.update!(
        status:         :pending,
        retry_count:    next_retry_count,
        retry_after:    interval.from_now,
        failure_reason: :business
      )
      Rails.logger.warn("[OutboxRelayJob] Evento #{event.id} falhou por negócio (tentativa #{next_retry_count}/#{OutboxEvent::MAX_RETRIES}), próxima em #{interval / 60} min: #{error.message}")
    end
  end
end
