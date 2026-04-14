module ValidationDocuments
  class Reject < Base
    class InvalidTransitionError < StandardError; end
    class MissingReasonError < StandardError; end

    def initialize(document:, user:, reason:)
      @document = document
      @user = user
      @reason = reason
    end

    def call
      transaction do
        document.lock!
        ensure_pending!
        ensure_reason!
        reject_document!
        log_rejection!
        record_outbox!
      end
      ::OutboxRelayJob.perform_later
      document
    end

    private

    attr_reader :document, :user, :reason

    def ensure_pending!
      return if document.status_pending?

      raise InvalidTransitionError, "Document must be pending to be rejected"
    end

    def ensure_reason!
      raise MissingReasonError, "Reason is required" if reason.blank?
    end

    def reject_document!
      document.update!(status: :rejected)
    end

    def log_rejection!
      log_activity(
        document: document,
        user: user,
        action: :rejected,
        reason: reason
      )
    end

    def record_outbox!
      ::OutboxEventRepository.record(
        document: document,
        user: user,
        event: "rejected",
        reason: reason
      )
    end
  end
end
