# spec/factories/validation_documents.rb
FactoryBot.define do
  factory :validation_document do
    association :candidate

    document_type { :curriculum }
    description { "Documento de teste" }

    # não precisa setar status → vem do default do banco

    after(:build) do |doc|
      doc.file.attach(
        io: StringIO.new("fake file"),
        filename: "test.pdf",
        content_type: "application/pdf"
      )
    end
  end
end
