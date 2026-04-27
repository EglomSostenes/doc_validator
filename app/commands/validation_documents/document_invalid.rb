# app/errors/validation_documents/document_invalid.rb
module ValidationDocuments
  class DocumentInvalid < StandardError
    attr_reader :document

    def initialize(document)
      @document = document
      super("Document is invalid: #{document.errors.full_messages.join(', ')}")
    end
  end
end
