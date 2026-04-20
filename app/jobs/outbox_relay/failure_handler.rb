module OutboxRelay
  class FailureHandler
    def self.for(error)
      if error.is_a?(EventPublisher::InfrastructureError) ||
         error.is_a?(RabbitMQHealth::InfrastructureNotReady)
        InfrastructureFailure.new
      else
        BusinessFailure.new
      end
    end

    def handle(event, error)
      raise NotImplementedError
    end

    private

    def exhaust!(event, error, retry_count:)
      event.update!(
        status:        :failed,
        retry_field => retry_count,
        failure_reason: failure_reason
      )
      Rails.logger.error("[OutboxRelayJob] Evento #{event.id} esgotou tentativas de #{failure_reason}: #{error.message}")
    end

    def schedule!(event, error, retry_count:)
      interval = retry_intervals[retry_count - 1]
      event.update!(
        status:          :pending,
        retry_field      => retry_count,
        retry_after_field => interval.from_now,
        failure_reason:  failure_reason
      )
      Rails.logger.warn("[OutboxRelayJob] Evento #{event.id} falhou por #{failure_reason} (tentativa #{retry_count}/#{max_retries}), próxima em #{interval / 60} min: #{error.message}")
    end
  end
end
