require "rails_helper"

RSpec.describe ValidationDocuments::Reject do
  subject(:call_service) do
    described_class.call(
      document: document,
      user: user,
      reason: reason
    )
  end

  let(:user) { create(:user) }
  let(:reason) { "Documento inválido" }

  describe "success" do
    let(:document) { create(:validation_document, status: :pending) }

    it "altera status para rejected" do
      expect { call_service }
        .to change { document.reload.status }
        .from("pending").to("rejected")
    end

    it "cria activity" do
      expect { call_service }
        .to change(DocumentActivity, :count).by(1)

      activity = DocumentActivity.last

      expect(activity.action).to eq("rejected")
      expect(activity.reason).to eq(reason)
      expect(activity.user).to eq(user)
      expect(activity.validation_document).to eq(document)
    end

    it "retorna o documento" do
      expect(call_service).to eq(document)
    end
  end

  describe "failure" do
    context "quando já está aprovado" do
      let(:document) { create(:validation_document, status: :approved) }

      it "levanta erro de transição" do
        expect { call_service }
          .to raise_error(ValidationDocuments::Reject::InvalidTransitionError)
      end

      it "não altera nada" do
        begin
          call_service
        rescue ValidationDocuments::Reject::InvalidTransitionError
        end

        expect(document.reload.status).to eq("approved")
      end
    end

    context "quando já está rejeitado" do
      let(:document) { create(:validation_document, status: :rejected) }

      it "levanta erro de transição" do
        expect { call_service }
          .to raise_error(ValidationDocuments::Reject::InvalidTransitionError)
      end

      it "não altera nada" do
        begin
          call_service
        rescue ValidationDocuments::Reject::InvalidTransitionError
        end

        expect(document.reload.status).to eq("rejected")
      end
    end

    context "quando reason está em branco" do
      let(:document) { create(:validation_document, status: :pending) }
      let(:reason) { nil }

      it "levanta erro" do
        expect { call_service }
          .to raise_error(ValidationDocuments::Reject::MissingReasonError)
      end
    end
  end
end
