RSpec.configure do |config|
  config.before(:each) do
    # Impede que a conexão real seja aberta
    allow(Bunny).to receive(:new).and_return(double("Bunny::Session", start: true, create_channel: double("Channel")))
    # Impede que o setup das filas tente rodar no RabbitMQ real
    allow(RabbitMQ).to receive(:setup_queues).and_return(true)
  end
end
