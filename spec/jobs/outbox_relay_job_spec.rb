require "rails_helper"

RSpec.describe OutboxRelayJob, type: :job do
  # Incluímos o contexto para garantir que o Job execute por padrão no CI
  include_context "com outbox ativado"

  describe "#perform" do
    let!(:pending_event_1) { create(:outbox_event, status: :pending) }
    let!(:pending_event_2) { create(:outbox_event, status: :pending) }
    let!(:published_event) { create(:outbox_event, :published) }
    let!(:failed_event)    { create(:outbox_event, :failed) }

    context "quando o relay está desativado via configuração" do
      before do
        # Sobrescrevemos o shared_context apenas para este cenário de teste
        allow(OutboxConfig).to receive(:direct_publish_enabled?).and_return(false)
        allow(EventPublisher).to receive(:publish)
      end

      it "não busca eventos pendentes e não chama o EventPublisher" do
        expect(OutboxEvent).not_to receive(:publishable)
        described_class.new.perform
        expect(EventPublisher).not_to have_received(:publish)
      end

      it "não altera o status de nenhum evento" do
        described_class.new.perform
        expect(pending_event_1.reload).to be_status_pending
        expect(pending_event_2.reload).to be_status_pending
      end
    end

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

        expect(pending_event_1.reload).to be_status_published
        expect(pending_event_2.reload).to be_status_published
      end

      it "preenche published_at" do
        described_class.new.perform

        expect(pending_event_1.reload.published_at).to be_present
        expect(pending_event_2.reload.published_at).to be_present
      end

      it "não altera o status dos demais eventos" do
        described_class.new.perform

        expect(published_event.reload).to be_status_published
        expect(failed_event.reload).to be_status_failed
      end
    end

    context "quando a publicação falha com erro de negócio" do
      before do
        allow(EventPublisher).to receive(:publish).and_raise(StandardError, "connection refused")
        allow(Rails.logger).to receive(:warn)
        allow(Rails.logger).to receive(:error)
      end

      context "e ainda há tentativas disponíveis" do
        it "mantém o evento como pending" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_status_pending
          expect(pending_event_2.reload).to be_status_pending
        end

        it "incrementa o retry_count" do
          described_class.new.perform

          expect(pending_event_1.reload.retry_count).to eq(1)
          expect(pending_event_2.reload.retry_count).to eq(1)
        end

        it "não altera o infrastructure_retry_count" do
          described_class.new.perform

          expect(pending_event_1.reload.infrastructure_retry_count).to eq(0)
          expect(pending_event_2.reload.infrastructure_retry_count).to eq(0)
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

        it "marca failure_reason como business" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_failure_reason_business
          expect(pending_event_2.reload).to be_failure_reason_business
        end

        it "loga como warn" do
          described_class.new.perform

          expect(Rails.logger).to have_received(:warn).with(
            /\[OutboxRelayJob\] Evento #{pending_event_1.id} falhou por business/
          )
          expect(Rails.logger).to have_received(:warn).with(
            /\[OutboxRelayJob\] Evento #{pending_event_2.id} falhou por business/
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

          expect(pending_event_1.reload).to be_status_failed
          expect(pending_event_2.reload).to be_status_failed
        end

        it "registra o retry_count final" do
          described_class.new.perform

          expect(pending_event_1.reload.retry_count).to eq(OutboxEvent::MAX_RETRIES)
          expect(pending_event_2.reload.retry_count).to eq(OutboxEvent::MAX_RETRIES)
        end

        it "marca failure_reason como business" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_failure_reason_business
          expect(pending_event_2.reload).to be_failure_reason_business
        end

        it "loga como error" do
          described_class.new.perform

          expect(Rails.logger).to have_received(:error).with(
            /\[OutboxRelayJob\] Evento #{pending_event_1.id} esgotou tentativas de business/
          )
          expect(Rails.logger).to have_received(:error).with(
            /\[OutboxRelayJob\] Evento #{pending_event_2.id} esgotou tentativas de business/
          )
        end

        it "inclui a mensagem de exceção no log" do
          described_class.new.perform

          expect(Rails.logger).to have_received(:error).with(/connection refused/).at_least(:once)
        end

        it "não preenche published_at" do
          described_class.new.perform

          expect(pending_event_1.reload.published_at).to be_nil
          expect(pending_event_2.reload.published_at).to be_nil
        end
      end
    end

    context "quando a publicação falha com erro de infraestrutura" do
      before do
        allow(EventPublisher).to receive(:publish).and_raise(EventPublisher::InfrastructureError, "rabbit fora")
        allow(Rails.logger).to receive(:warn)
        allow(Rails.logger).to receive(:error)
      end

      context "e ainda há tentativas disponíveis" do
        it "mantém o evento como pending" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_status_pending
          expect(pending_event_2.reload).to be_status_pending
        end

        it "incrementa o infrastructure_retry_count" do
          described_class.new.perform

          expect(pending_event_1.reload.infrastructure_retry_count).to eq(1)
          expect(pending_event_2.reload.infrastructure_retry_count).to eq(1)
        end

        it "não altera o retry_count de negócio" do
          described_class.new.perform

          expect(pending_event_1.reload.retry_count).to eq(0)
          expect(pending_event_2.reload.retry_count).to eq(0)
        end

        it "agenda o infrastructure_retry_after" do
          described_class.new.perform

          expect(pending_event_1.reload.infrastructure_retry_after).to be_present
          expect(pending_event_2.reload.infrastructure_retry_after).to be_present
        end

        it "não preenche retry_after de negócio" do
          described_class.new.perform

          expect(pending_event_1.reload.retry_after).to be_nil
          expect(pending_event_2.reload.retry_after).to be_nil
        end

        it "marca failure_reason como infrastructure" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_failure_reason_infrastructure
          expect(pending_event_2.reload).to be_failure_reason_infrastructure
        end

        it "loga como warn" do
          described_class.new.perform

          expect(Rails.logger).to have_received(:warn).with(
            /\[OutboxRelayJob\] Evento #{pending_event_1.id} falhou por infrastructure/
          )
        end

        it "inclui o número da tentativa no log" do
          described_class.new.perform

          expect(Rails.logger).to have_received(:warn).with(
            /tentativa 1\/#{OutboxEvent::MAX_INFRASTRUCTURE_RETRIES}/
          ).at_least(:once)
        end
      end

      context "e esgotou as tentativas de infraestrutura" do
        before do
          pending_event_1.update!(infrastructure_retry_count: OutboxEvent::MAX_INFRASTRUCTURE_RETRIES - 1)
          pending_event_2.update!(infrastructure_retry_count: OutboxEvent::MAX_INFRASTRUCTURE_RETRIES - 1)
        end

        it "marca os eventos como failed" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_status_failed
          expect(pending_event_2.reload).to be_status_failed
        end

        it "registra o infrastructure_retry_count final" do
          described_class.new.perform

          expect(pending_event_1.reload.infrastructure_retry_count).to eq(OutboxEvent::MAX_INFRASTRUCTURE_RETRIES)
          expect(pending_event_2.reload.infrastructure_retry_count).to eq(OutboxEvent::MAX_INFRASTRUCTURE_RETRIES)
        end

        it "não altera o retry_count de negócio" do
          described_class.new.perform

          expect(pending_event_1.reload.retry_count).to eq(0)
          expect(pending_event_2.reload.retry_count).to eq(0)
        end

        it "marca failure_reason como infrastructure" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_failure_reason_infrastructure
          expect(pending_event_2.reload).to be_failure_reason_infrastructure
        end

        it "loga como error" do
          described_class.new.perform

          expect(Rails.logger).to have_received(:error).with(
            /\[OutboxRelayJob\] Evento #{pending_event_1.id} esgotou tentativas de infrastructure/
          )
        end
      end
    end

    context "quando o health check falha" do
      before do
        allow(RabbitMQHealth).to receive(:check!).and_raise(
          RabbitMQHealth::InfrastructureNotReady, "fila não encontrada"
        )
        allow(Rails.logger).to receive(:error)
        allow(EventPublisher).to receive(:publish)
      end

      it "não chama o EventPublisher" do
        described_class.new.perform

        expect(EventPublisher).not_to have_received(:publish)
      end

      it "loga o erro de infraestrutura" do
        described_class.new.perform

        expect(Rails.logger).to have_received(:error).with(/Infraestrutura indisponível/)
      end

      it "aplica retry de infra em todos os eventos pendentes" do
        described_class.new.perform

        expect(pending_event_1.reload.infrastructure_retry_count).to eq(1)
        expect(pending_event_2.reload.infrastructure_retry_count).to eq(1)
      end

      it "mantém os eventos como pending" do
        described_class.new.perform

        expect(pending_event_1.reload).to be_status_pending
        expect(pending_event_2.reload).to be_status_pending
      end

      it "agenda infrastructure_retry_after" do
        described_class.new.perform

        expect(pending_event_1.reload.infrastructure_retry_after).to be_present
        expect(pending_event_2.reload.infrastructure_retry_after).to be_present
      end

      it "marca failure_reason como infrastructure" do
        described_class.new.perform

        expect(pending_event_1.reload).to be_failure_reason_infrastructure
        expect(pending_event_2.reload).to be_failure_reason_infrastructure
      end

      it "não altera eventos já publicados ou com falha" do
        described_class.new.perform

        expect(published_event.reload).to be_status_published
        expect(failed_event.reload).to be_status_failed
      end

      context "e o evento esgotou as tentativas de infra" do
        before do
          pending_event_1.update!(infrastructure_retry_count: OutboxEvent::MAX_INFRASTRUCTURE_RETRIES - 1)
        end

        it "marca o evento como failed" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_status_failed
        end

        it "registra o infrastructure_retry_count final" do
          described_class.new.perform

          expect(pending_event_1.reload.infrastructure_retry_count).to eq(OutboxEvent::MAX_INFRASTRUCTURE_RETRIES)
        end

        it "marca failure_reason como infrastructure" do
          described_class.new.perform

          expect(pending_event_1.reload).to be_failure_reason_infrastructure
        end

        it "continua processando os demais eventos do batch" do
          described_class.new.perform

          expect(pending_event_2.reload.infrastructure_retry_count).to eq(1)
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

        expect(pending_event_2.reload).to be_status_published
      end

      it "mantém o evento com falha como pending" do
        described_class.new.perform

        expect(pending_event_1.reload).to be_status_pending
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
