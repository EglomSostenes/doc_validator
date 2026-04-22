# db/seeds/relay_test.rb
#
# Seed para testar o relay Go de forma isolada.
#
# Fluxo de uso:
#   1. Subir apenas o Postgres (docker compose ... up db)
#   2. Rodar migrations: rails db:migrate
#   3. Rodar este seed: rails runner db/seeds/relay_test.rb
#   4. Derrubar web/worker/nginx/minio, manter só o Postgres
#   5. Executar relay_test_reset.sql para limpar contadores
#   6. Subir o relay Go e verificar funcionamento

puts "==> Limpando dados anteriores do seed..."
OutboxEvent.delete_all
ValidationDocument.delete_all
Candidate.delete_all
User.delete_all
Company.delete_all

# ── 1. Empresa ────────────────────────────────────────────────────────────────
puts "==> Criando empresa..."
company = Company.create!(name: "Empresa Relay Test")

# ── 2. Usuário admin ──────────────────────────────────────────────────────────
puts "==> Criando usuário admin..."
user = User.create!(
  company:               company,
  name:                  "Admin Relay",
  email:                 "admin@relaytest.com",
  password:              "123456",
  password_confirmation: "123456",
  role:                  :admin
)

# ── 3. Candidato ──────────────────────────────────────────────────────────────
puts "==> Criando candidato..."
candidate = Candidate.create!(
  company:      company,
  name:         "João Silva",
  email:        "joao.silva@relaytest.com",
  phone:        "11999999999",
  desired_role: "Dev Backend"
)

# ── 4. Documentos + OutboxEvents ──────────────────────────────────────────────
# Criamos os documentos com um PDF mínimo válido e geramos os outbox_events
# manualmente via OutboxEventRepository, exatamente como a aplicação faria
# em produção — sem depender do worker ou do RabbitMQ.

puts "==> Criando documentos e outbox_events..."

documents = [
  { document_type: :curriculum, label: "Curriculo"  },
  { document_type: :diploma,    label: "Diploma 1"  },
  { document_type: :diploma,    label: "Diploma 2"  }
]

# PDF mínimo válido — suficiente para o ActiveStorage aceitar sem erros
MINIMAL_PDF = "%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\nxref\n0 1\n" \
              "0000000000 65535 f \ntrailer\n<< /Size 1 /Root 1 0 R >>\nstartxref\n9\n%%EOF"

documents.each_with_index do |attrs, i|
  doc = ValidationDocument.new(
    candidate:     candidate,
    document_type: attrs[:document_type],
    description:   "#{attrs[:label]} — seed de teste relay"
  )

  doc.file.attach(
    io:           StringIO.new(MINIMAL_PDF),
    filename:     "#{attrs[:document_type]}_#{i + 1}.pdf",
    content_type: "application/pdf"
  )

  doc.save!

  OutboxEventRepository.record(
    document: doc,
    user:     user,
    event:    :created
  )

  puts "    [OK] #{attrs[:label]} → outbox_event criado (document_id: #{doc.id})"
end

# ── Resumo ────────────────────────────────────────────────────────────────────
puts ""
puts "==> Seed concluído!"
puts ""
puts "    Company   id: #{company.id}   → #{company.name}"
puts "    User      id: #{user.id}      → #{user.email}"
puts "    Candidate id: #{candidate.id} → #{candidate.name}"
puts ""
puts "    OutboxEvents pendentes:"
OutboxEvent.status_pending.order(:id).each do |e|
  puts "      id: #{e.id}  event_type: #{e.event_type}  status: #{e.status}"
end
puts ""
puts "==> Proximos passos:"
puts "    1. Pare web / worker / nginx / minio"
puts "    2. Execute no Postgres: psql -f relay_test_reset.sql"
puts "    3. Suba o relay Go: docker compose up --build"
