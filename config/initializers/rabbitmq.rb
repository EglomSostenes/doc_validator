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

  # Mudamos para manter um canal persistente por processo
  def self.channel
    @channel ||= connection.create_channel
  end

  def self.exchange
    @exchange ||= channel.topic(config[:exchange], durable: true)
  end

  # Novo método para garantir a infraestrutura
  def self.setup_queues
    # Garante a existência da exchange
    current_exchange = self.exchange

    # Declara a fila principal de auditoria/processamento
    # Durable: true garante que a fila não suma se o RabbitMQ reiniciar
    queue = channel.queue("doc_validator.main_queue", durable: true)

    # Faz o Bind: Vincula a fila à exchange para ouvir todos os eventos de documentos
    queue.bind(current_exchange, routing_key: "document.#")

    Rails.logger.info "[RabbitMQ] Infraestrutura de filas configurada com sucesso."
  rescue => e
    Rails.logger.error "[RabbitMQ] Erro ao configurar filas: #{e.message}"
  end

  Rails.application.config.after_initialize do
    # O código dentro deste bloco só executa quando o Rails termina de carregar
    # Evitamos rodar em testes para não poluir o RabbitMQ local durante o RSpec
    RabbitMQ.setup_queues unless Rails.env.test?
  end
end
