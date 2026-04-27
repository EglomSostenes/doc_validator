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

  describe "validação de arquivo" do
    describe "tipo de conteúdo" do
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
        expect(document.errors[:file]).to include("possui um formato de conteúdo inválido")
      end

      it "rejeita arquivo de texto" do
        document.file.attach(
          io: StringIO.new("plain text content"),
          filename: "doc.txt",
          content_type: "text/plain"
        )
        expect(document).not_to be_valid
        expect(document.errors[:file]).to include("possui um formato de conteúdo inválido")
      end
    end

    describe "tamanho do arquivo" do
      it "rejeita arquivo maior que 10MB" do
        # Simula um arquivo de 11MB
        big_file = StringIO.new("0" * 11.megabytes)

        document.file.attach(
          io: big_file,
          filename: "huge.pdf",
          content_type: "application/pdf"
        )

        expect(document).not_to be_valid
        expect(document.errors[:file]).to include("é muito grande. O tamanho máximo permitido é 10MB.")
      end

      it "aceita arquivo com exatamente 10MB ou menos" do
        small_file = StringIO.new("0" * 5.megabytes)

        document.file.attach(
          io: small_file,
          filename: "normal.pdf",
          content_type: "application/pdf"
        )

        expect(document).to be_valid
      end
    end
  end

  describe "#approve!" do
    context "quando o documento está pendente" do
      it "muda o status para approved" do
        document.save!
        document.approve!
        expect(document.reload).to be_status_approved
      end
    end

    context "quando o documento não está pendente" do
      it "levanta InvalidTransitionError se já aprovado" do
        document.save!
        document.update!(status: :approved)

        expect { document.approve! }
          .to raise_error(ValidationDocuments::InvalidTransitionError, /must be pending/)
      end

      it "levanta InvalidTransitionError se já rejeitado" do
        document.save!
        document.update!(status: :rejected)

        expect { document.approve! }
          .to raise_error(ValidationDocuments::InvalidTransitionError, /must be pending/)
      end

      it "não altera o status" do
        document.save!
        document.update!(status: :rejected)

        expect { document.approve! rescue nil }
          .not_to change { document.reload.status }
      end
    end
  end

  describe "#reject!" do
    context "quando o documento está pendente e o motivo é informado" do
      it "muda o status para rejected" do
        document.save!
        document.reject!("documento ilegível")
        expect(document.reload).to be_status_rejected
      end
    end

    context "quando o motivo está ausente" do
      it "levanta MissingReasonError com reason nil" do
        document.save!

        expect { document.reject!(nil) }
          .to raise_error(ValidationDocuments::MissingReasonError, /Reason is required/)
      end

      it "levanta MissingReasonError com reason em branco" do
        document.save!

        expect { document.reject!("") }
          .to raise_error(ValidationDocuments::MissingReasonError, /Reason is required/)
      end

      it "não altera o status" do
        document.save!

        expect { document.reject!("") rescue nil }
          .not_to change { document.reload.status }
      end
    end

    context "quando o documento não está pendente" do
      it "levanta InvalidTransitionError se já aprovado" do
        document.save!
        document.update!(status: :approved)

        expect { document.reject!("motivo") }
          .to raise_error(ValidationDocuments::InvalidTransitionError, /must be pending/)
      end

      it "levanta InvalidTransitionError se já rejeitado" do
        document.save!
        document.update!(status: :rejected)

        expect { document.reject!("motivo") }
          .to raise_error(ValidationDocuments::InvalidTransitionError, /must be pending/)
      end

      it "não altera o status" do
        document.save!
        document.update!(status: :approved)

        expect { document.reject!("motivo") rescue nil }
          .not_to change { document.reload.status }
      end
    end
  end





  describe "scopes" do
    let(:candidate) { create(:candidate) }

    let!(:pending_curriculum)  { create(:validation_document, candidate: candidate, status: :pending,  document_type: :curriculum) }
    let!(:approved_diploma)    { create(:validation_document, candidate: candidate, status: :approved, document_type: :diploma) }
    let!(:rejected_curriculum) { create(:validation_document, candidate: candidate, status: :rejected, document_type: :curriculum) }

    describe ".by_status" do
      it "retorna apenas documentos com o status informado" do
        expect(ValidationDocument.by_status("pending")).to contain_exactly(pending_curriculum)
      end

      it "retorna todos quando status é nil" do
        expect(ValidationDocument.by_status(nil).count).to eq(3)
      end

      it "retorna todos quando status é blank" do
        expect(ValidationDocument.by_status("").count).to eq(3)
      end
    end

    describe ".by_type" do
      it "retorna apenas documentos com o tipo informado" do
        expect(ValidationDocument.by_type("curriculum")).to contain_exactly(pending_curriculum, rejected_curriculum)
      end

      it "retorna todos quando tipo é nil" do
        expect(ValidationDocument.by_type(nil).count).to eq(3)
      end

      it "retorna todos quando tipo é blank" do
        expect(ValidationDocument.by_type("").count).to eq(3)
      end
    end

    describe ".search" do
      let!(:doc_com_descricao) { create(:validation_document, candidate: candidate, description: "RG autenticado") }

      it "retorna documentos cuja descrição contém o termo" do
        expect(ValidationDocument.search("autenticado")).to contain_exactly(doc_com_descricao)
      end

      it "é case insensitive" do
        expect(ValidationDocument.search("AUTENTICADO")).to contain_exactly(doc_com_descricao)
      end

      it "retorna todos quando o termo é nil" do
        expect(ValidationDocument.search(nil).count).to eq(4)
      end

      it "retorna todos quando o termo é blank" do
        expect(ValidationDocument.search("").count).to eq(4)
      end

      it "não é vulnerável a injeção via caracteres especiais do LIKE" do
        expect { ValidationDocument.search("%_%").to_a }.not_to raise_error
        expect(ValidationDocument.search("%_%")).not_to include(doc_com_descricao)
      end
    end
  end
end
