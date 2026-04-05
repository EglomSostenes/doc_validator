class OutboxEventRepository
  def self.record(document:, user:, event:, reason: nil)
    routing_key = "document.#{event}"

    OutboxEvent.create!(
      event_type: routing_key,
      payload: {
        event:     routing_key,
        timestamp: Time.current.iso8601,
        data: {
          document_id:    document.id,
          document_type:  document.document_type,
          candidate_id:   document.candidate.id,
          candidate_name: document.candidate.name,
          company_id:     document.candidate.company_id,
          actor_email:    user.email,
          reason:         reason.presence
        }
      }
    )
  end
end
