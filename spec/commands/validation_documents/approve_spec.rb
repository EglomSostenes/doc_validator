# spec/commands/validation_documents/approve_spec.rb
require 'rails_helper'

RSpec.describe ValidationDocuments::Approve do
  subject(:call_service) do
    described_class.call(
      document: document,
      user: user,
      reason: reason
    )
  end

  let(:user) { create(:user) }
  let(:document) { create(:validation_document, status: "pending") }
  let(:reason) { "Documento válido" }

  describe "success" do
    it "atualiza o status para approved" do
      call_service
      expect(document.reload.status).to eq("approved")
    end

    it "cria uma activity" do
      expect { call_service }
        .to change(DocumentActivity, :count).by(1)
    end

    it "loga corretamente a aprovação" do
      call_service
      activity = document.document_activities.last

      expect(activity.action).to eq("approved")
      expect(activity.user).to eq(user)
      expect(activity.reason).to eq(reason)
    end

    it "retorna o documento" do
      expect(call_service).to eq(document)
    end
  end

  describe "failure" do
    context "quando já está aprovado" do
      let(:document) { create(:validation_document, status: "approved") }

      it "levanta erro de transição" do
        expect { call_service }
          .to raise_error(ValidationDocuments::InvalidTransitionError)
      end

      it "não altera status nem cria activity" do
        expect {
          begin
            call_service
          rescue ValidationDocuments::InvalidTransitionError
          end
        }.not_to change(DocumentActivity, :count)

        expect(document.reload.status).to eq("approved")
      end
    end

    context "quando já está rejeitado" do
      let(:document) { create(:validation_document, status: "rejected") }

      it "levanta erro de transição" do
        expect { call_service }
          .to raise_error(ValidationDocuments::InvalidTransitionError)
      end

      it "não altera status nem cria activity" do
        expect {
          begin
            call_service
          rescue ValidationDocuments::InvalidTransitionError
          end
        }.not_to change(DocumentActivity, :count)

        expect(document.reload.status).to eq("rejected")
      end
    end
  end
end
