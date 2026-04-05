# app/commands/validation_documents/create.rb
module ValidationDocuments
  class Create < Base
    def initialize(candidate:, params:, user:)
      @candidate = candidate
      @params = params
      @user = user
    end

    def call
      document = nil
      transaction do
        document = build_and_save_document!
        log_creation!(document)
        record_outbox!(document)
      end
      ::OutboxRelayJob.perform_later
      document
    end

    private

    attr_reader :candidate, :params, :user

    def build_and_save_document!
      document = candidate.validation_documents.new(params)
      document.save!
      document
    end

    def log_creation!(document)
      log_activity(
        document: document,
        user: user,
        action: "created"
      )
    end

    def record_outbox!(document)
      ::OutboxEventRepository.record(
        document: document,
        user: user,
        event: "created"
      )
    end
  end
end
