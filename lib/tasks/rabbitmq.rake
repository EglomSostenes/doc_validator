namespace :rabbitmq do
  desc "Provisiona exchanges, filas e bindings a partir de config/rabbitmq_definitions.json"
  task provision: :environment do
    definitions = JSON.parse(
      File.read(Rails.root.join("config/rabbitmq_definitions.json")),
      symbolize_names: true
    )

    channel = RabbitMQ.channel

    definitions[:exchanges].each do |ex|
      channel.topic(ex[:name], durable: ex[:durable], auto_delete: ex[:auto_delete])
      puts "[RabbitMQ] Exchange declarado: #{ex[:name]}"
    end

    definitions[:queues].each do |q|
      channel.queue(q[:name], durable: q[:durable], arguments: stringify_keys(q[:arguments]))
      puts "[RabbitMQ] Fila declarada: #{q[:name]}"
    end

    definitions[:bindings].each do |b|
      queue    = channel.queue(b[:destination], passive: true)
      exchange = channel.topic(b[:source], passive: true)
      queue.bind(exchange, routing_key: b[:routing_key])
      puts "[RabbitMQ] Binding: #{b[:destination]} ← #{b[:source]} [#{b[:routing_key]}]"
    end

    puts "[RabbitMQ] Provisionamento concluído."

    # Valida imediatamente após provisionar
    Rake::Task["rabbitmq:health"].invoke

  rescue => e
    abort "[RabbitMQ] Falha no provisionamento: #{e.message}"
  end

  desc "Verifica se a infraestrutura mínima do RabbitMQ está disponível"
  task health: :environment do
    status = RabbitMQHealth.check

    status.details.each do |queue, result|
      if result[:ok]
        puts "[RabbitMQ] ✓ #{queue}"
      else
        warn "[RabbitMQ] ✗ #{queue} — #{result[:error]}"
      end
    end

    abort "[RabbitMQ] Health check falhou." unless status.healthy
    puts "[RabbitMQ] Health check OK."
  end

  def stringify_keys(hash)
    hash.transform_keys(&:to_s)
  end
end
