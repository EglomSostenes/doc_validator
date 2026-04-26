module ValidationDocuments
  class Approve < Base
    def initialize(document:, user:, reason: nil)
      @document = document
      @user = user
      @reason = reason
    end

    private

    attr_reader :document

    def perform_action!
      document.approve!
      document
    end
  end
end
