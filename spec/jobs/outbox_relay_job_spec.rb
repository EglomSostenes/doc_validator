require "rails_helper"

RSpec.describe OutboxRelayJob, type: :job do
  describe "#perform" do
    let!(:pending_event_1) { create(:outbox_event, status: :pending) }
    let!(:pending_event_2) { create(:outbox_event, status: :pending) }
    let!(:published_event) { create(:outbox_event, :published) }
    let!(:failed_event)    { create(:outbox_event, :failed) }

    context "quando a publicação é bem sucedida" do
      before do
        allow(EventPublisher).to receive(:publish).and_return(true)
      end

      it "publica todos os eventos pendentes" do
        described_class.new.perform

        expect(EventPublisher).to have_received(:publish).with(pending_event_1)
        expect(EventPublisher).to have_received(:publish).with(pending_event_2)
      end

      it "não publica eventos já publicados" do
        described_class.new.perform

        expect(EventPublisher).not_to have_received(:publish).with(published_event)
      end

      it "não publica eventos com falha" do
        described_class.new.perform

        expect(EventPublisher).not_to have_received(:publish).with(failed_event)
      end

      it "marca os eventos como published" do
        described_class.new.perform

        expect(pending_event_1.reload).to be_published
        expect(pending_event_2.reload).to be_published
      end

      it "preenche published_at" do
        described_class.new.perform

        expect(pending_event_1.reload.published_at).to be_present
        expect(pending_event_2.reload.published_at).to be_present
      end

      it "não altera o status dos demais eventos" do
        described_class.new.perform

        expect(published_event.reload).to be_published
        expect(failed_event.reload).to be_failed
      end
    end

    context "quando a publicação falha" do
      before do
        allow(EventPublisher).to receive(:publish).and_raise(StandardError, "connection refused")
        allow(Rails.logger).to receive(:error)
      end

      it "marca o evento como pending com retry agendado na primeira falha" do
        described_class.new.perform

        expect(pending_event_1.reload).to be_pending
        expect(pending_event_1.reload.retry_count).to eq(1)
        expect(pending_event_1.reload.retry_after).to be_present

        expect(pending_event_2.reload).to be_pending
        expect(pending_event_2.reload.retry_count).to eq(1)
        expect(pending_event_2.reload.retry_after).to be_present
      end

      it "não atualiza published_at" do
        described_class.new.perform

        expect(pending_event_1.reload.published_at).to be_nil
        expect(pending_event_2.reload.published_at).to be_nil
      end

      it "loga o erro" do
        described_class.new.perform

        expect(Rails.logger).to have_received(:error).with(
          /\[OutboxRelayJob\] Evento #{pending_event_1.id} falhou/
        )
      end

      it "continua processando os demais eventos mesmo após falha" do
        described_class.new.perform

        expect(EventPublisher).to have_received(:publish).with(pending_event_1)
        expect(EventPublisher).to have_received(:publish).with(pending_event_2)
      end

      it "marca como failed ao esgotar as tentativas" do
        pending_event_1.update!(retry_count: OutboxEvent::MAX_RETRIES - 1)
        pending_event_2.update!(retry_count: OutboxEvent::MAX_RETRIES - 1)

        described_class.new.perform

        expect(pending_event_1.reload).to be_failed
        expect(pending_event_2.reload).to be_failed
      end
    end
  end
end
