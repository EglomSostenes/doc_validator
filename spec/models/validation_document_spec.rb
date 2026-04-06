require 'rails_helper'

RSpec.describe ValidationDocument, type: :model do
  subject(:document) { build(:validation_document) }

  # associações
  it { should belong_to(:candidate) }
  it { should have_many(:document_activities).dependent(:destroy) }

  # validações
  it { should validate_presence_of(:candidate) }
  it { should validate_presence_of(:document_type) }
  it { should validate_presence_of(:status) }

  # enums
  describe "enums" do
    it "define status corretamente" do
      expect(described_class.statuses).to eq({
        "pending" => 0,
        "approved" => 1,
        "rejected" => 2
      })
    end

    it "define document_type corretamente" do
      expect(described_class.document_types).to eq({
        "curriculum" => 0,
        "diploma" => 1
      })
    end

    it "gera métodos com prefix" do
      expect(document).to respond_to(:status_pending?)
      expect(document).to respond_to(:document_type_curriculum?)
    end
  end

  # comportamento real
  describe "defaults" do
    it "inicia com status pending por padrão" do
      document.save!
      expect(document.status).to eq("pending")
    end
  end

  describe "file attachment" do
    it "é válido com arquivo" do
      expect(document).to be_valid
    end

    it "é inválido sem arquivo" do
      document.file.detach
      expect(document).not_to be_valid
    end
  end

  describe "validação de tipo de arquivo" do
    it "aceita PDF" do
      document.file.attach(
        io: StringIO.new("%PDF-1.4 fake content"),
        filename: "test.pdf",
        content_type: "application/pdf"
      )
      expect(document).to be_valid
    end

    it "aceita imagem JPEG" do
      document.file.attach(
        io: StringIO.new("fake jpeg content"),
        filename: "test.jpg",
        content_type: "image/jpeg"
      )
      expect(document).to be_valid
    end

    it "aceita imagem PNG" do
      document.file.attach(
        io: StringIO.new("fake png content"),
        filename: "test.png",
        content_type: "image/png"
      )
      expect(document).to be_valid
    end

    it "aceita imagem WEBP" do
      document.file.attach(
        io: StringIO.new("fake webp content"),
        filename: "test.webp",
        content_type: "image/webp"
      )
      expect(document).to be_valid
    end

    it "rejeita arquivo executável" do
      document.file.attach(
        io: StringIO.new("fake executable"),
        filename: "malicious.sh",
        content_type: "application/x-sh"
      )
      expect(document).not_to be_valid
      expect(document.errors[:file]).to include("deve ser PDF ou imagem (JPG, PNG, WEBP)")
    end

    it "rejeita arquivo de texto" do
      document.file.attach(
        io: StringIO.new("plain text content"),
        filename: "doc.txt",
        content_type: "text/plain"
      )
      expect(document).not_to be_valid
      expect(document.errors[:file]).to include("deve ser PDF ou imagem (JPG, PNG, WEBP)")
    end
  end
end
