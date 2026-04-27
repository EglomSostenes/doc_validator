RSpec.describe ValidationDocuments::DocumentInvalid do
  let(:document) { build(:validation_document, document_type: nil) }

  before { document.valid? }

  it "carrega o documento inválido" do
    error = described_class.new(document)
    expect(error.document).to eq(document)
  end

  it "gera mensagem com os erros do documento" do
    error = described_class.new(document)
    expect(error.message).to include("Tipo de documento não pode ficar em branco")
  end

  it "é uma subclasse de StandardError" do
    expect(described_class.ancestors).to include(StandardError)
  end
end
