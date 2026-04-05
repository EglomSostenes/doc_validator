class OutboxRelayJob < ApplicationJob
  queue_as :events

  def perform
    OutboxEvent.publishable.each do |event|
      EventPublisher.publish(event)
      event.update!(status: :published, published_at: Time.current)
    rescue => e
      event.update!(status: :failed)
      Rails.logger.error("[OutboxRelayJob] Evento #{event.id} falhou: #{e.message}")
    end
  end
end
