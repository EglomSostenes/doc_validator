module ValidationDocuments
  class Reject < Base
    def initialize(document:, user:, reason:)
      @document = document
      @user = user
      @reason = reason
    end

    private

    attr_reader :document

    def run_validations!
      document.lock!
      ensure_pending!
      ensure_reason!
    end

    def perform_action!
      document.update!(status: :rejected)
      document
    end

    def ensure_pending!
      return if document.status_pending?

      raise InvalidTransitionError, "Document must be pending to be rejected"
    end

    def ensure_reason!
      raise MissingReasonError, "Reason is required" if reason.blank?
    end
  end
end
