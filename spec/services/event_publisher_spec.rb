require "rails_helper"

RSpec.describe EventPublisher do
  describe ".publish" do
    let(:outbox_event) { create(:outbox_event) }
    let(:exchange)     { instance_double(Bunny::Exchange) }
    let(:channel)      { instance_double(Bunny::Channel) }

    before do
      allow(RabbitMQ).to receive(:exchange).and_return(exchange)
      allow(RabbitMQ).to receive(:channel).and_return(channel)
      allow(exchange).to receive(:publish)
      allow(channel).to receive(:wait_for_confirms).and_return(true)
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

    it "inclui event_id e published_at no JSON final" do
      described_class.publish(outbox_event)

      expect(exchange).to have_received(:publish) do |json_payload, _options|
        parsed_payload = JSON.parse(json_payload)

        expect(parsed_payload["event_id"]).to eq(outbox_event.id)
        expect(parsed_payload["published_at"]).to be_present
        expect(parsed_payload["data"]["document_id"]).to eq(outbox_event.payload["data"]["document_id"])
      end
    end

    it "publica com persistent true" do
      described_class.publish(outbox_event)
      expect(exchange).to have_received(:publish).with(anything, hash_including(persistent: true))
    end

    it "publica com content_type application/json" do
      described_class.publish(outbox_event)
      expect(exchange).to have_received(:publish).with(anything, hash_including(content_type: "application/json"))
    end

    context "quando o RabbitMQ não confirma a entrega" do
      before do
        allow(channel).to receive(:wait_for_confirms).and_return(false)
        allow(RabbitMQ).to receive(:reset!)
      end

      it "levanta InfrastructureError" do
        expect { described_class.publish(outbox_event) }
          .to raise_error(EventPublisher::InfrastructureError, /não confirmou/)
      end

      it "chama reset!" do
        described_class.publish(outbox_event) rescue nil
        expect(RabbitMQ).to have_received(:reset!)
      end
    end

    context "quando ocorre erro de conexão do Bunny" do
      before do
        allow(exchange).to receive(:publish).and_raise(Bunny::ConnectionClosedError.new(nil))
        allow(RabbitMQ).to receive(:reset!)
      end

      it "levanta InfrastructureError" do
        expect { described_class.publish(outbox_event) }
          .to raise_error(EventPublisher::InfrastructureError)
      end

      it "chama reset!" do
        described_class.publish(outbox_event) rescue nil
        expect(RabbitMQ).to have_received(:reset!)
      end
    end

    context "quando ocorre erro genérico" do
      before do
        allow(exchange).to receive(:publish).and_raise(StandardError, "erro inesperado")
        allow(RabbitMQ).to receive(:reset!)
        allow(Rails.logger).to receive(:error)
      end

      it "propaga o erro original" do
        expect { described_class.publish(outbox_event) }
          .to raise_error(StandardError, "erro inesperado")
      end

      it "chama reset!" do
        described_class.publish(outbox_event) rescue nil
        expect(RabbitMQ).to have_received(:reset!)
      end

      it "loga o erro" do
        described_class.publish(outbox_event) rescue nil
        expect(Rails.logger).to have_received(:error).with(/\[EventPublisher\] Falha ao publicar/)
      end
    end
  end
end
