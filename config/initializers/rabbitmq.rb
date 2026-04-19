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
    # Verifica a conexão antes de validar o canal —
    # se a conexão caiu, o canal também é inválido independente do seu estado
    @channel = nil unless @connection&.open? && @channel&.open?
    @channel ||= connection.create_channel.tap(&:confirm_select)
  end

  def self.exchange
    # Verifica conexão e canal — se qualquer um estiver inconsistente,
    # o exchange precisa ser recriado do zero
    @exchange = nil unless @connection&.open? && @channel&.open?
    @exchange ||= channel.topic(config[:exchange], durable: true)
  end

  def self.setup_queues
    current_exchange = exchange

    # Fila principal — mensagens que falham no consumer vão para a retry
    main_queue = channel.queue("doc_validator.main_queue", durable: true, arguments: {
      "x-dead-letter-exchange"    => config[:exchange],
      "x-dead-letter-routing-key" => "doc_validator.retry"
    })
    main_queue.bind(current_exchange, routing_key: "document.#")

    # Fila de retry — aguarda TTL e devolve ao exchange principal
    retry_queue = channel.queue("doc_validator.retry_queue", durable: true, arguments: {
      "x-dead-letter-exchange"    => config[:exchange],
      "x-dead-letter-routing-key" => "document.retry",
      "x-message-ttl"             => 30_000
    })
    retry_queue.bind(current_exchange, routing_key: "doc_validator.retry")

    # Dead letter queue — mensagens que esgotaram tentativas no consumer
    dlq = channel.queue("doc_validator.dead_letter_queue", durable: true)
    dlq.bind(current_exchange, routing_key: "document.dead_letter")

    Rails.logger.info "[RabbitMQ] Infraestrutura de filas configurada com sucesso."
  rescue => e
    Rails.logger.error "[RabbitMQ] Erro ao configurar filas: #{e.message}"
  end

  Rails.application.config.after_initialize do
    RabbitMQ.setup_queues unless Rails.env.test?
  end
end
