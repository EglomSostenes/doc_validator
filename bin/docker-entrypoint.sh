#!/bin/bash
set -e

rm -f /app/tmp/pids/server.pid

bundle exec rails db:create
bundle exec rails db:migrate

# Cria tabelas do Solid Queue se não existirem
bundle exec rails runner "
  unless ActiveRecord::Base.connection.table_exists?('solid_queue_jobs')
    load Rails.root.join('db/queue_schema.rb')
  end
"

exec "$@"