module RabbitMQ
  def self.config
    @config ||= Rails.application.config_for(:rabbitmq)
  end

  def self.reset!
    @exchange = nil
    @channel&.close rescue nil
    @channel = nil
    @connection&.close rescue nil
    @connection = nil
  end

  def self.connection
    @connection = nil unless @connection&.open?
    @connection ||= Bunny.new(
      host:     config[:host],
      port:     config[:port],
      username: config[:user],
      password: config[:password],
      vhost:    config[:vhost]
    ).tap(&:start)
  end

  def self.channel
    @channel = nil unless @channel&.open?
    @channel ||= connection.create_channel.tap(&:confirm_select)
  end

  def self.exchange
    @exchange = nil unless @channel&.open?
    @exchange ||= channel.topic(config[:exchange], durable: true)
  end

  def self.setup_queues
    current_exchange = self.exchange
    queue = channel.queue("doc_validator.main_queue", durable: true)
    queue.bind(current_exchange, routing_key: "document.#")
    Rails.logger.info "[RabbitMQ] Infraestrutura de filas configurada com sucesso."
  rescue => e
    Rails.logger.error "[RabbitMQ] Erro ao configurar filas: #{e.message}"
  end

  Rails.application.config.after_initialize do
    RabbitMQ.setup_queues unless Rails.env.test?
  end
end
