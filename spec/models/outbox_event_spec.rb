require "rails_helper"

RSpec.describe OutboxEvent, type: :model do
  describe "validations" do
    it { is_expected.to validate_presence_of(:event_type) }
    it { is_expected.to validate_presence_of(:payload) }
  end

  describe "enums" do
    it { is_expected.to define_enum_for(:status).with_values(pending: 0, published: 1, failed: 2) }
  end

  describe "scopes" do
    describe ".publishable" do
      let!(:pending_event)   { create(:outbox_event, status: :pending) }
      let!(:published_event) { create(:outbox_event, :published) }
      let!(:failed_event)    { create(:outbox_event, :failed) }

      it "retorna apenas eventos pendentes" do
        expect(OutboxEvent.publishable).to contain_exactly(pending_event)
      end

      it "ordena por created_at ascendente" do
        older_event = create(:outbox_event, status: :pending, created_at: 1.hour.ago)
        expect(OutboxEvent.publishable.first).to eq(older_event)
      end

      it "não retorna eventos publicados" do
        expect(OutboxEvent.publishable).not_to include(published_event)
      end

      it "não retorna eventos com falha" do
        expect(OutboxEvent.publishable).not_to include(failed_event)
      end
    end
  end

  describe "status transitions" do
    subject(:event) { create(:outbox_event) }

    it "inicia como pending" do
      expect(event).to be_pending
    end

    it "pode ser marcado como published" do
      event.published!
      expect(event).to be_published
    end

    it "pode ser marcado como failed" do
      event.failed!
      expect(event).to be_failed
    end
  end
end
