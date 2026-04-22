class OutboxRelayJob < ApplicationJob
  queue_as :events

  BATCH_SIZE = 100

  def perform
    return unless OutboxConfig.direct_publish_enabled?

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
      OutboxRelay::FailureHandler.for(e).handle(event, e)
    end
  rescue RabbitMQHealth::InfrastructureNotReady => e
    Rails.logger.error("[OutboxRelayJob] Infraestrutura indisponível, aplicando retry em eventos pendentes: #{e.message}")

    OutboxEvent.publishable
               .limit(BATCH_SIZE)
               .each do |event|
      OutboxRelay::InfrastructureFailure.new.handle(event, e)
    end
  end
end
