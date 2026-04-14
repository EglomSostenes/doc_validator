require "rails_helper"

RSpec.describe EventPublisher do
  describe ".publish" do
    let(:outbox_event) { create(:outbox_event) }
    let(:exchange)     { instance_double(Bunny::Exchange) }

    before do
      allow(RabbitMQ).to receive(:exchange).and_return(exchange)
      allow(exchange).to receive(:publish)
    end

    it "publica no exchange correto" do
      described_class.publish(outbox_event)
      expect(RabbitMQ).to have_received(:exchange)
    end

    it "publica com o routing_key correto" do
      described_class.publish(outbox_event)
      expect(exchange).to have_received(:publish).with(
        anything,
        hash_including(routing_key: outbox_event.event_type)
      )
    end

    # TESTE CHAVE: Valida se o payload contém os dados novos de infraestrutura
    it "inclui event_id e published_at no JSON final" do
      described_class.publish(outbox_event)

      expect(exchange).to have_received(:publish) do |json_payload, _options|
        parsed_payload = JSON.parse(json_payload)

        expect(parsed_payload["event_id"]).to eq(outbox_event.id)
        expect(parsed_payload["published_at"]).to be_present
        # Garante que os dados originais do negócio continuam lá
        expect(parsed_payload["data"]["document_id"]).to eq(outbox_event.payload["data"]["document_id"])
      end
    end

    it "publica com persistent true" do
      described_class.publish(outbox_event)
      expect(exchange).to have_received(:publish).with(anything, hash_including(persistent: true))
    end

    context "quando o RabbitMQ falha" do
      before do
        allow(exchange).to receive(:publish).and_raise(StandardError, "connection refused")
        allow(Rails.logger).to receive(:error)
      end

      it "loga o erro e o propaga" do
        expect { described_class.publish(outbox_event) }.to raise_error(StandardError, "connection refused")
        expect(Rails.logger).to have_received(:error).with(/\[EventPublisher\] Falha ao publicar/)
      end
    end
  end
end
