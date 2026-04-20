module OutboxRelay
  class InfrastructureFailure < FailureHandler
    def handle(event, error)
      next_retry_count = event.infrastructure_retry_count + 1

      if next_retry_count >= max_retries
        exhaust!(event, error, retry_count: next_retry_count)
      else
        schedule!(event, error, retry_count: next_retry_count)
      end
    end

    private

    def failure_reason   = :infrastructure
    def max_retries      = OutboxEvent::MAX_INFRASTRUCTURE_RETRIES
    def retry_intervals  = OutboxEvent::INFRASTRUCTURE_RETRY_INTERVALS
    def retry_field      = :infrastructure_retry_count
    def retry_after_field = :infrastructure_retry_after
  end
end
