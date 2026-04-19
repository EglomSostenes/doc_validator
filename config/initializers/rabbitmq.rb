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

  Rails.application.config.to_prepare do
    next if Rails.env.test?

    status = ::RabbitMQHealth.check
    unless status.healthy
      status.details.each do |queue, result|
        Rails.logger.error("[RabbitMQ] #{queue}: #{result[:error]}") unless result[:ok]
      end
      Rails.logger.error("[RabbitMQ] Infraestrutura incompleta — execute: rails rabbitmq:provision")
    end
  end
end
