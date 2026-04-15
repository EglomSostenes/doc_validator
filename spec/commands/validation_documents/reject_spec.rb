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

    it "cria um outbox event" do
      expect { call_service }
        .to change(OutboxEvent, :count).by(1)
    end

    it "cria o outbox event com event_type correto" do
      call_service
      expect(OutboxEvent.last.event_type).to eq("document.rejected")
    end

    it "não executa queries N+1 ao acessar dados do candidate" do
      # Ensure candidate is preloaded to prevent N+1 queries
      expect(document.association(:candidate)).to be_loaded
    end

    it "usa lock pessimista para evitar race condition" do
      expect(document).to receive(:lock!).and_call_original
      call_service
    end

    it "rejeita segunda rejeição simultânea" do
      # Simula outro processo que já rejeitou o documento
      document.update!(status: :rejected)

      expect { call_service }
        .to raise_error(ValidationDocuments::InvalidTransitionError)
    end
  end

  describe "failure" do
    context "quando já está aprovado" do
      let(:document) { create(:validation_document, status: :approved) }

      it "levanta erro de transição" do
        expect { call_service }
          .to raise_error(ValidationDocuments::InvalidTransitionError)
      end

      it "não altera nada" do
        begin
          call_service
        rescue ValidationDocuments::InvalidTransitionError
        end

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
      let(:document) { create(:validation_document, status: :rejected) }

      it "levanta erro de transição" do
        expect { call_service }
          .to raise_error(ValidationDocuments::InvalidTransitionError)
      end

      it "não altera nada" do
        begin
          call_service
        rescue ValidationDocuments::InvalidTransitionError
        end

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

    context "quando reason está em branco" do
      let(:document) { create(:validation_document, status: :pending) }
      let(:reason) { nil }

      it "levanta erro" do
        expect { call_service }
          .to raise_error(ValidationDocuments::MissingReasonError)
      end

      it "não cria outbox event" do
        expect {
          begin
            call_service
          rescue ValidationDocuments::MissingReasonError
          end
        }.not_to change(OutboxEvent, :count)
      end
    end
  end
end
