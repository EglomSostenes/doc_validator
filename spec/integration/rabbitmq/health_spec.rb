require "rails_helper"

RSpec.describe RabbitMQHealth, :integration do
  before(:all) { RabbitMQ.reset! }
  after(:all)  { RabbitMQ.reset! }

  describe ".check" do
    it "retorna status saudável quando as filas existem" do
      status = described_class.check
      expect(status.healthy).to be true
    end

    it "detalha cada fila verificada" do
      status = described_class.check
      described_class::REQUIRED_QUEUES.each do |queue_name|
        expect(status.details[queue_name]).to eq({ ok: true })
      end
    end
  end

  describe ".check!" do
    it "não levanta exceção quando a infraestrutura está ok" do
      expect { described_class.check! }.not_to raise_error
    end

    it "levanta InfrastructureNotReady quando uma fila não existe" do
      allow(described_class).to receive(:check_queue).and_return(
        { ok: false, error: "fila não encontrada" }
      )

      expect { described_class.check! }.to raise_error(
        described_class::InfrastructureNotReady
      )
    end
  end
end
