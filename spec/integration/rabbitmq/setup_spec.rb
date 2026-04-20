require "rails_helper"

RSpec.describe "RabbitMQ Infrastructure", :integration do
  before(:all) do
    RabbitMQ.reset!
  end

  after(:all) { RabbitMQ.reset! }

  let(:channel) { RabbitMQ.channel }
  let(:management_url) { "http://#{ENV.fetch('RABBITMQ_HOST', 'localhost')}:15672/api" }
  let(:credentials) { [ ENV.fetch("RABBITMQ_USER", "doc_validator"), ENV.fetch("RABBITMQ_PASSWORD", "senha123") ] }

  def queue_info(queue_name)
    uri = URI("#{management_url}/queues/%2F/#{URI.encode_www_form_component(queue_name)}")
    req = Net::HTTP::Get.new(uri)
    req.basic_auth(*credentials)
    res = Net::HTTP.start(uri.hostname, uri.port) { |http| http.request(req) }
    JSON.parse(res.body)
  end

  it "conecta e abre o canal com confirmação" do
    expect(RabbitMQ.connection).to be_open
    expect(channel).to be_open
  end

  it "declara o exchange como topic durável" do
    exchange = RabbitMQ.exchange
    expect(exchange.name).to eq("doc_validator.events")
    expect(exchange.type).to eq(:topic)
    expect(exchange).to be_durable
  end

  it "cria a main_queue com dead letter configurado" do
    info = queue_info("doc_validator.main_queue")
    expect(info.dig("arguments", "x-dead-letter-exchange")).to eq("doc_validator.events")
    expect(info.dig("arguments", "x-dead-letter-routing-key")).to eq("doc_validator.retry")
  end

  it "cria a retry_queue com TTL e dead letter configurado" do
    info = queue_info("doc_validator.retry_queue")
    expect(info.dig("arguments", "x-message-ttl")).to eq(30_000)
    expect(info.dig("arguments", "x-dead-letter-routing-key")).to eq("document.retry")
  end

  it "cria a dead_letter_queue" do
    info = queue_info("doc_validator.dead_letter_queue")
    expect(info["durable"]).to be true
  end
end
