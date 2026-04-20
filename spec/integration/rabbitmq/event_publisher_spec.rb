require "rails_helper"

RSpec.describe EventPublisher, :integration do
  before(:all) do
    RabbitMQ.reset!
  end

  after(:all) { RabbitMQ.reset! }

  before(:each) do
    RabbitMQ.channel
             .queue("doc_validator.main_queue", durable: true, passive: true)
             .purge
  end

  let(:outbox_event) do
    OutboxEvent.create!(
      event_type: "document.created",
      status:     :pending,
      payload:    { document_id: 1, filename: "test.pdf" }
    )
  end

  describe "publicação" do
    it "publica sem erros e recebe confirmação do broker" do
      expect { described_class.publish(outbox_event) }.not_to raise_error
    end

    it "entrega a mensagem na main_queue" do
      described_class.publish(outbox_event)

      queue = RabbitMQ.channel.queue("doc_validator.main_queue", durable: true, passive: true)
      _delivery, _props, body = queue.pop

      expect(body).to be_present
    end
  end

  describe "formato do payload" do
    before { described_class.publish(outbox_event) }

    let(:payload) do
      queue = RabbitMQ.channel.queue("doc_validator.main_queue", durable: true, passive: true)
      _, _, body = queue.pop
      JSON.parse(body)
    end

    it "inclui os dados do evento" do
      expect(payload).to include(
        "document_id" => 1,
        "filename"    => "test.pdf"
      )
    end

    it "inclui event_id adicionado pelo publisher" do
      expect(payload["event_id"]).to eq(outbox_event.id)
    end

    it "inclui published_at adicionado pelo publisher" do
      expect(payload["published_at"]).to be_present
    end
  end
end
