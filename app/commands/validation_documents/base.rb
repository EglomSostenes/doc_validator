module ValidationDocuments
  class Base
    def self.call(**args)
      new(**args).call
    end

    def call
      execute_workflow
    end

    private

    def execute_workflow
      document = nil
      transaction do
        run_validations!
        document = perform_action!
        log_activity!(document)
        record_outbox!(document)
      end
      ::OutboxRelayJob.perform_later if OutboxConfig.direct_publish_enabled?
      document
    end

    # Methods to be implemented by subclasses
    def run_validations!
      # Default: no validations
    end

    def perform_action!
      raise NotImplementedError, "Subclasses must implement perform_action!"
    end

    def log_activity!(document)
      log_activity(
        document: document,
        user: user,
        action: action_name,
        reason: reason
      )
    end

    def record_outbox!(document)
      ::OutboxEventRepository.record(
        document: document,
        user: user,
        event: action_name,
        reason: reason
      )
    end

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

    # Helper methods for subclasses
    def action_name
      case self.class.name.demodulize
      when "Approve" then "approved"
      when "Reject" then "rejected"
      when "Create" then "created"
      else self.class.name.demodulize.underscore
      end
    end

    def user
      @user
    end

    def reason
      @reason
    end
  end
end
