module OutboxRelay
  class BusinessFailure < FailureHandler
    def handle(event, error)
      next_retry_count = event.retry_count + 1

      if next_retry_count >= max_retries
        exhaust!(event, error, retry_count: next_retry_count)
      else
        schedule!(event, error, retry_count: next_retry_count)
      end
    end

    private

    def failure_reason    = :business
    def max_retries       = OutboxEvent::MAX_RETRIES
    def retry_intervals   = OutboxEvent::RETRY_INTERVALS
    def retry_field       = :retry_count
    def retry_after_field = :retry_after
  end
end
