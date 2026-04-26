module ValidationDocuments
  class Reject < Base
    def initialize(document:, user:, reason:)
      @document = document
      @user = user
      @reason = reason
    end

    private

    attr_reader :document

    def perform_action!
      document.reject!(reason)
      document
    end
  end
end
