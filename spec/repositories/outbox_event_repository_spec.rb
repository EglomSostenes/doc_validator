require "rails_helper"

RSpec.describe OutboxEventRepository do
  describe ".record" do
    let(:company)   { create(:company) }
    let(:candidate) { create(:candidate, company: company) }
    let(:document)  { create(:validation_document, candidate: candidate) }
    let(:user)      { create(:user, company: company) }

    subject(:record) do
      described_class.record(
        document: document,
        user:     user,
        event:    event,
        reason:   reason
      )
    end

    context "quando o evento é created" do
      let(:event)  { "created" }
      let(:reason) { nil }

      it "cria um OutboxEvent" do
        expect { record }.to change(OutboxEvent, :count).by(1)
      end

      it "define o event_type corretamente" do
        expect(record.event_type).to eq("document.created")
      end

      it "define o status como pending" do
        expect(record).to be_status_pending
      end

      it "não define published_at" do
        expect(record.published_at).to be_nil
      end

      it "monta o payload corretamente" do
        payload = record.payload

        expect(payload["event"]).to eq("document.created")
        expect(payload["data"]["document_id"]).to eq(document.id)
        expect(payload["data"]["document_type"]).to eq(document.document_type)
        expect(payload["data"]["candidate_id"]).to eq(candidate.id)
        expect(payload["data"]["candidate_name"]).to eq(candidate.name)
        expect(payload["data"]["company_id"]).to eq(company.id)
        expect(payload["data"]["actor_email"]).to eq(user.email)
        expect(payload["data"]["reason"]).to be_nil
      end

      it "inclui timestamp no payload" do
        expect(record.payload["timestamp"]).to be_present
      end

      it "inicia retry_count em 0" do
        expect(record.retry_count).to eq(0)
      end

      it "inicia infrastructure_retry_count em 0" do
        expect(record.infrastructure_retry_count).to eq(0)
      end

      it "não define failure_reason" do
        expect(record.failure_reason).to be_nil
      end
    end

    context "quando o evento é approved" do
      let(:event)  { "approved" }
      let(:reason) { "Documento válido" }

      it "define o event_type corretamente" do
        expect(record.event_type).to eq("document.approved")
      end

      it "inclui o reason no payload" do
        expect(record.payload["data"]["reason"]).to eq("Documento válido")
      end

      it "define o status como pending" do
        expect(record).to be_status_pending
      end
    end

    context "quando o evento é rejected" do
      let(:event)  { "rejected" }
      let(:reason) { "Documento ilegível" }

      it "define o event_type corretamente" do
        expect(record.event_type).to eq("document.rejected")
      end

      it "inclui o reason no payload" do
        expect(record.payload["data"]["reason"]).to eq("Documento ilegível")
      end

      it "define o status como pending" do
        expect(record).to be_status_pending
      end
    end

    context "quando reason é string vazia" do
      let(:event)  { "approved" }
      let(:reason) { "" }

      it "salva reason como nil no payload" do
        expect(record.payload["data"]["reason"]).to be_nil
      end
    end
  end
end
