# app/commands/validation_documents/approve.rb
module ValidationDocuments
  class InvalidTransitionError < StandardError; end

  class Approve < Base
    def initialize(document:, user:, reason: nil)
      @document = document
      @user = user
      @reason = reason
    end

    def call
      transaction do
        document.lock!
        ensure_pending!
        approve_document!
        log_approval!
        record_outbox!
      end
      ::OutboxRelayJob.perform_later
      document
    end

    private

    attr_reader :document, :user, :reason

    def ensure_pending!
      return if document.status_pending?

      raise InvalidTransitionError, "Document must be pending to be approved"
    end

    def approve_document!
      document.update!(status: "approved")
    end

    def log_approval!
      log_activity(
        document: document,
        user: user,
        action: "approved",
        reason: reason
      )
    end

    def record_outbox!
      ::OutboxEventRepository.record(
        document: document,
        user: user,
        event: "approved",
        reason: reason
      )
    end
  end
end
