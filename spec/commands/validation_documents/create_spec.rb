require 'rails_helper'

RSpec.describe ValidationDocuments::Create do
  subject(:call_service) do
    described_class.call(
      candidate: candidate,
      params: params,
      user: user
    )
  end

  let(:user) { create(:user) }
  let(:candidate) { create(:candidate) }

  let(:params) do
    {
      document_type: :curriculum,
      description: "Currículo",
      file: file
    }
  end

  let(:file) do
    fixture_file_upload("spec/fixtures/files/test.pdf", "application/pdf")
  end

  describe "success" do
    it "cria um document" do
      expect { call_service }
        .to change(ValidationDocument, :count).by(1)
    end

    it "cria uma activity" do
      expect { call_service }
        .to change(DocumentActivity, :count).by(1)
    end

    it "associa corretamente" do
      document = call_service

      expect(document.candidate).to eq(candidate)
    end

    it "loga como created" do
      document = call_service
      activity = document.document_activities.last

      expect(activity.action).to eq("created")
      expect(activity.user).to eq(user)
    end

    it "retorna o document persistido" do
      expect(call_service).to be_persisted
    end

    it "cria um outbox event" do
      expect { call_service }
        .to change(OutboxEvent, :count).by(1)
    end

    it "cria o outbox event com event_type correto" do
      call_service
      expect(OutboxEvent.last.event_type).to eq("document.created")
    end
  end

  describe "failure" do
    let(:params) { { document_type: nil } }

    it "não cria document" do
      expect {
        expect { call_service }.to raise_error(ActiveRecord::RecordInvalid)
      }.not_to change(ValidationDocument, :count)
    end

    it "não cria activity" do
      expect {
        begin
          call_service
        rescue ActiveRecord::RecordInvalid
        end
      }.not_to change(DocumentActivity, :count)
    end

    it "não cria outbox event" do
      expect {
        begin
          call_service
        rescue ActiveRecord::RecordInvalid
        end
      }.not_to change(OutboxEvent, :count)
    end
  end
end
