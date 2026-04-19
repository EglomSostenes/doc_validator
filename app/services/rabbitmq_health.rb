module RabbitMQHealth
  REQUIRED_QUEUES = %w[
    doc_validator.main_queue
  ].freeze

  HealthStatus = Data.define(:healthy, :details)

  CONNECTION_ERRORS = [
    Bunny::ConnectionClosedError,
    Bunny::TCPConnectionFailed,
    Bunny::NetworkFailure,
    Bunny::ChannelAlreadyClosed
  ].freeze

  def self.check
    results = REQUIRED_QUEUES.each_with_object({}) do |queue_name, memo|
      memo[queue_name] = check_queue(queue_name)
    end

    healthy = results.values.all? { |r| r[:ok] }
    HealthStatus.new(healthy: healthy, details: results)
  rescue *CONNECTION_ERRORS => e
    RabbitMQ.reset!
    HealthStatus.new(
      healthy: false,
      details: { connection: { ok: false, error: "falha de conexão: #{e.message}" } }
    )
  rescue => e
    HealthStatus.new(
      healthy: false,
      details: { connection: { ok: false, error: e.message } }
    )
  end

  def self.check!
    status = check
    raise InfrastructureNotReady, format_errors(status.details) unless status.healthy
    status
  end

  InfrastructureNotReady = Class.new(StandardError)

  private

  def self.check_queue(queue_name)
    RabbitMQ.channel.queue(queue_name, passive: true)
    { ok: true }
  rescue Bunny::NotFound
    { ok: false, error: "fila '#{queue_name}' não encontrada — execute rails rabbitmq:provision" }
  rescue *CONNECTION_ERRORS => e
    RabbitMQ.reset!
    { ok: false, error: "falha de conexão ao verificar '#{queue_name}': #{e.message}" }
  end

  def self.format_errors(details)
    details.reject { |_, r| r[:ok] }
           .map    { |queue, r| "#{queue}: #{r[:error]}" }
           .join(", ")
  end
end
