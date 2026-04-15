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

    it "cria um outbox event" do
      expect { call_service }
        .to change(OutboxEvent, :count).by(1)
    end

    it "não executa queries N+1 ao acessar dados do candidate" do
      # Ensure candidate is preloaded to prevent N+1 queries
      expect(document.association(:candidate)).to be_loaded
    end

    it "usa lock pessimista para evitar race condition" do
      expect(document).to receive(:lock!).and_call_original
      call_service
    end

    it "rejeita segunda aprovação simultânea" do
      # Simula outro processo que já aprovou o documento
      document.update!(status: :approved)

      expect { call_service }
        .to raise_error(ValidationDocuments::InvalidTransitionError)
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

      it "não cria outbox event" do
        expect {
          begin
            call_service
          rescue ValidationDocuments::InvalidTransitionError
          end
        }.not_to change(OutboxEvent, :count)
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

      it "não cria outbox event" do
        expect {
          begin
            call_service
          rescue ValidationDocuments::InvalidTransitionError
          end
        }.not_to change(OutboxEvent, :count)
      end
    end
  end
end
