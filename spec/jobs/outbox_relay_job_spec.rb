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
        allow(Rails.logger).to receive(:warn)
        allow(Rails.logger).to receive(:error)
      end

      context "e ainda há tentativas disponíveis" do
        it "mantém o evento como pending" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_pending
          expect(pending_event_2.reload).to be_pending
        end

        it "incrementa o retry_count" do
          described_class.new.perform

          expect(pending_event_1.reload.retry_count).to eq(1)
          expect(pending_event_2.reload.retry_count).to eq(1)
        end

        it "agenda o retry_after" do
          described_class.new.perform

          expect(pending_event_1.reload.retry_after).to be_present
          expect(pending_event_2.reload.retry_after).to be_present
        end

        it "não preenche published_at" do
          described_class.new.perform

          expect(pending_event_1.reload.published_at).to be_nil
          expect(pending_event_2.reload.published_at).to be_nil
        end

        it "loga como warn" do
          described_class.new.perform

          expect(Rails.logger).to have_received(:warn).with(
            /\[OutboxRelayJob\] Evento #{pending_event_1.id} falhou/
          )
          expect(Rails.logger).to have_received(:warn).with(
            /\[OutboxRelayJob\] Evento #{pending_event_2.id} falhou/
          )
        end

        it "inclui o número da tentativa no log" do
          described_class.new.perform

          expect(Rails.logger).to have_received(:warn).with(
            /tentativa 1\/#{OutboxEvent::MAX_RETRIES}/
          ).at_least(:once)
        end

        it "continua processando os demais eventos mesmo após falha" do
          described_class.new.perform

          expect(EventPublisher).to have_received(:publish).with(pending_event_1)
          expect(EventPublisher).to have_received(:publish).with(pending_event_2)
        end
      end

      context "e esgotou as tentativas" do
        before do
          pending_event_1.update!(retry_count: OutboxEvent::MAX_RETRIES - 1)
          pending_event_2.update!(retry_count: OutboxEvent::MAX_RETRIES - 1)
        end

        it "marca os eventos como failed" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_failed
          expect(pending_event_2.reload).to be_failed
        end

        it "registra o retry_count final" do
          described_class.new.perform

          expect(pending_event_1.reload.retry_count).to eq(OutboxEvent::MAX_RETRIES)
          expect(pending_event_2.reload.retry_count).to eq(OutboxEvent::MAX_RETRIES)
        end

        it "loga como error" do
          described_class.new.perform

          expect(Rails.logger).to have_received(:error).with(
            /\[OutboxRelayJob\] Evento #{pending_event_1.id} esgotou tentativas/
          )
          expect(Rails.logger).to have_received(:error).with(
            /\[OutboxRelayJob\] Evento #{pending_event_2.id} esgotou tentativas/
          )
        end

        it "inclui a mensagem de exceção no log" do
          described_class.new.perform

          expect(Rails.logger).to have_received(:error).with(
            /connection refused/
          ).at_least(:once)
        end

        it "não preenche published_at" do
          described_class.new.perform

          expect(pending_event_1.reload.published_at).to be_nil
          expect(pending_event_2.reload.published_at).to be_nil
        end
      end
    end

    context "quando apenas um evento falha" do
      before do
        allow(EventPublisher).to receive(:publish).with(pending_event_1).and_raise(StandardError, "falha parcial")
        allow(EventPublisher).to receive(:publish).with(pending_event_2).and_return(true)
        allow(Rails.logger).to receive(:warn)
      end

      it "publica o evento sem falha" do
        described_class.new.perform

        expect(pending_event_2.reload).to be_published
      end

      it "mantém o evento com falha como pending" do
        described_class.new.perform

        expect(pending_event_1.reload).to be_pending
      end

      it "não interrompe o processamento do lote" do
        described_class.new.perform

        expect(EventPublisher).to have_received(:publish).with(pending_event_1)
        expect(EventPublisher).to have_received(:publish).with(pending_event_2)
      end
    end

    context "quando não há eventos pendentes" do
      before do
        OutboxEvent.where(status: :pending).delete_all
        allow(EventPublisher).to receive(:publish)
      end

      it "não chama o publisher" do
        described_class.new.perform

        expect(EventPublisher).not_to have_received(:publish)
      end
    end

    context "com controle de concorrência (SKIP LOCKED)" do
      it "respeita o limite do batch" do
        create_list(:outbox_event, OutboxRelayJob::BATCH_SIZE + 10, status: :pending)

        allow(EventPublisher).to receive(:publish).and_return(true)

        described_class.new.perform

        expect(EventPublisher).to have_received(:publish).exactly(OutboxRelayJob::BATCH_SIZE).times
      end
    end
  end
end
