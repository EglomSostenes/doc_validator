module ValidationDocuments
  class Approve < Base
    def initialize(document:, user:, reason: nil)
      @document = document
      @user = user
      @reason = reason
    end

    def call
      transaction do
        validate_transition!

        @document.update!(status: :approved)

        log_activity(
          document: @document,
          user: @user,
          action: :approved,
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
