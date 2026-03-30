# app/commands/validation_documents/create.rb
module ValidationDocuments
  class Create < Base
    def initialize(candidate:, params:, user:)
      @candidate = candidate
      @params = params
      @user = user
    end

    def call
      transaction do
        document = build_document
        document.save!

        log_activity(
          document: document,
          user: @user,
          action: :created
        )

        document
      end
    end

    private

    def build_document
      @candidate.validation_documents.new(@params)
    end
  end
end
