RSpec.configure do |config|
  config.before(:each) do |example|
    unless example.metadata[:integration]
      allow(Bunny).to receive(:new).and_return(
        double("Bunny::Session",
          start:          true,
          create_channel: double("Channel", confirm_select: true, open?: true),
          open?:          true
        )
      )
      allow(RabbitMQHealth).to receive(:check!).and_return(
        RabbitMQHealth::HealthStatus.new(healthy: true, details: {})
      )
    end
  end
end
