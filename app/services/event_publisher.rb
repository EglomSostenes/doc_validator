class EventPublisher
  def self.publish(outbox_event)
    RabbitMQ.exchange.publish(
      outbox_event.payload.to_json,
      routing_key:  outbox_event.event_type,
      persistent:   true,
      content_type: "application/json"
    )
  rescue => e
    Rails.logger.error("[EventPublisher] Falha ao publicar #{outbox_event.event_type}: #{e.message}")
    raise
  end
end
