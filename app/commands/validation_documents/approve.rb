# app/commands/validation_documents/approve.rb
module ValidationDocuments
  class Approve < Base
    def initialize(document:, user:, reason: nil)
      @document = document
      @user = user
      @reason = reason
    end

    private

    attr_reader :document

    def run_validations!
      document.lock!
      ensure_pending!
    end

    def perform_action!
      document.update!(status: "approved")
      document
    end

    def ensure_pending!
      return if document.status_pending?

      raise InvalidTransitionError, "Document must be pending to be approved"
    end
  end
end
