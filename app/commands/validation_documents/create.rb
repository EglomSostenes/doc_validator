# app/commands/validation_documents/create.rb
module ValidationDocuments
  class Create < Base
    def initialize(candidate:, params:, user:)
      @candidate = candidate
      @params = params
      @user = user
    end

    private

    attr_reader :candidate, :params

    def perform_action!
      document = candidate.validation_documents.new(params)
      document.save!
      document
    rescue ActiveRecord::RecordInvalid
      raise ValidationDocuments::DocumentInvalid.new(document)
    end
  end
end
