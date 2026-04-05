module RabbitMQ
  def self.config
    @config ||= Rails.application.config_for(:rabbitmq)
  end

  def self.connection
    @connection ||= Bunny.new(
      host:     config[:host],
      port:     config[:port],
      username: config[:user],
      password: config[:password],
      vhost:    config[:vhost]
    ).tap(&:start)
  end

  def self.channel
    connection.create_channel
  end

  def self.exchange
    channel.topic(config[:exchange], durable: true)
  end
end
