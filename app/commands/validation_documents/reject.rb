# app/commands/validation_documents/reject.rb
module ValidationDocuments
  class Reject < Base
    def initialize(document:, user:, reason: nil)
      @document = document
      @user = user
      @reason = reason
    end

    def call
      transaction do
        validate_transition!

        @document.update!(status: :rejected)

        log_activity(
          document: @document,
          user: @user,
          action: :rejected,
          reason: @reason
        )

        @document
      end
    end

    private

    def validate_transition!
      raise ActiveRecord::RecordInvalid.new(@document) unless @document.status_pending?
    end
  end
end
