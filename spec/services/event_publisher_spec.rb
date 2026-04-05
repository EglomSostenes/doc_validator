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
        outbox_event.payload.to_json,
        hash_including(routing_key: outbox_event.event_type)
      )
    end

    it "publica com persistent true" do
      described_class.publish(outbox_event)

      expect(exchange).to have_received(:publish).with(
        anything,
        hash_including(persistent: true)
      )
    end

    it "publica com content_type application/json" do
      described_class.publish(outbox_event)

      expect(exchange).to have_received(:publish).with(
        anything,
        hash_including(content_type: "application/json")
      )
    end

    it "serializa o payload como JSON" do
      described_class.publish(outbox_event)

      expect(exchange).to have_received(:publish).with(
        outbox_event.payload.to_json,
        anything
      )
    end

    context "quando o RabbitMQ falha" do
      before do
        allow(exchange).to receive(:publish).and_raise(StandardError, "connection refused")
        allow(Rails.logger).to receive(:error)
      end

      it "loga o erro" do
        expect { described_class.publish(outbox_event) }.to raise_error(StandardError)

        expect(Rails.logger).to have_received(:error).with(
          /\[EventPublisher\] Falha ao publicar #{outbox_event.event_type}/
        )
      end

      it "propaga o erro para o caller" do
        expect { described_class.publish(outbox_event) }.to raise_error(StandardError, "connection refused")
      end
    end
  end
end
