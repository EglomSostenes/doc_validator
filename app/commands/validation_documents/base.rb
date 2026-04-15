require_relative "errors"

module ValidationDocuments
  class Base
    def self.call(**args)
      new(**args).call
    end

    private

    def transaction(&block)
      ActiveRecord::Base.transaction(&block)
    end

    def log_activity(document:, user:, action:, reason: nil)
      document.document_activities.create!(
        user: user,
        action: action,
        reason: reason
      )
    end
  end
end
