class EventPublisher
  def self.publish(outbox_event)
    payload_to_send = full_payload(outbox_event)
    RabbitMQ.exchange.publish(
      payload_to_send.to_json,
      routing_key:  outbox_event.event_type,
      persistent:   true,
      content_type: "application/json"
    )
  rescue => e
    Rails.logger.error("[EventPublisher] Falha ao publicar #{outbox_event.event_type}: #{e.message}")
    raise
  end

  def self.full_payload(outbox_event)
    outbox_event.payload.merge(
      event_id: outbox_event.id,
      published_at: Time.current.iso8601
    )
  end

  private_class_method :full_payload
end
