require "rails_helper"

RSpec.describe OutboxEvent, type: :model do
  describe "validations" do
    it { is_expected.to validate_presence_of(:event_type) }
    it { is_expected.to validate_presence_of(:payload) }
  end

  describe "enums" do
    it { is_expected.to define_enum_for(:status).with_values(pending: 0, published: 1, failed: 2, processing: 3).with_prefix(:status) }
    it { is_expected.to define_enum_for(:failure_reason).with_values(business: "business", infrastructure: "infrastructure").backed_by_column_of_type(:string).with_prefix(:failure_reason) }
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

      context "com retry_after agendado" do
        it "não retorna evento com retry_after no futuro" do
          event = create(:outbox_event, status: :pending, retry_after: 10.minutes.from_now)
          expect(OutboxEvent.publishable).not_to include(event)
        end

        it "retorna evento com retry_after no passado" do
          event = create(:outbox_event, status: :pending, retry_after: 1.minute.ago)
          expect(OutboxEvent.publishable).to include(event)
        end

        it "retorna evento com retry_after nil" do
          event = create(:outbox_event, status: :pending, retry_after: nil)
          expect(OutboxEvent.publishable).to include(event)
        end
      end

      context "com infrastructure_retry_after agendado" do
        it "não retorna evento com infrastructure_retry_after no futuro" do
          event = create(:outbox_event, status: :pending, infrastructure_retry_after: 10.minutes.from_now)
          expect(OutboxEvent.publishable).not_to include(event)
        end

        it "retorna evento com infrastructure_retry_after no passado" do
          event = create(:outbox_event, status: :pending, infrastructure_retry_after: 1.minute.ago)
          expect(OutboxEvent.publishable).to include(event)
        end

        it "retorna evento com infrastructure_retry_after nil" do
          event = create(:outbox_event, status: :pending, infrastructure_retry_after: nil)
          expect(OutboxEvent.publishable).to include(event)
        end
      end

      context "quando ambos os retries estão agendados" do
        it "não retorna evento quando ambos estão no futuro" do
          event = create(:outbox_event, status: :pending,
            retry_after: 5.minutes.from_now,
            infrastructure_retry_after: 10.minutes.from_now)
          expect(OutboxEvent.publishable).not_to include(event)
        end

        it "não retorna evento quando apenas retry_after está no futuro" do
          event = create(:outbox_event, status: :pending,
            retry_after: 5.minutes.from_now,
            infrastructure_retry_after: 1.minute.ago)
          expect(OutboxEvent.publishable).not_to include(event)
        end

        it "não retorna evento quando apenas infrastructure_retry_after está no futuro" do
          event = create(:outbox_event, status: :pending,
            retry_after: 1.minute.ago,
            infrastructure_retry_after: 5.minutes.from_now)
          expect(OutboxEvent.publishable).not_to include(event)
        end
      end
    end
  end

  describe "status transitions" do
    subject(:event) { create(:outbox_event) }

    it "inicia como pending" do
      expect(event).to be_status_pending
    end

    it "pode ser marcado como published" do
      event.status_published!
      expect(event).to be_status_published
    end

    it "pode ser marcado como failed" do
      event.status_failed!
      expect(event).to be_status_failed
    end
  end

  describe "failure_reason" do
    subject(:event) { create(:outbox_event) }

    it "inicia sem failure_reason" do
      expect(event.failure_reason).to be_nil
    end

    it "pode ser marcado como business" do
      event.update!(failure_reason: :business)
      expect(event).to be_failure_reason_business
    end

    it "pode ser marcado como infrastructure" do
      event.update!(failure_reason: :infrastructure)
      expect(event).to be_failure_reason_infrastructure
    end
  end

  describe "contadores de retry" do
    subject(:event) { create(:outbox_event) }

    it "inicia retry_count com 0" do
      expect(event.retry_count).to eq(0)
    end

    it "inicia infrastructure_retry_count com 0" do
      expect(event.infrastructure_retry_count).to eq(0)
    end

    it "inicia retry_after como nil" do
      expect(event.retry_after).to be_nil
    end

    it "inicia infrastructure_retry_after como nil" do
      expect(event.infrastructure_retry_after).to be_nil
    end
  end
end
