# db/seeds/relay_test.rb
#
# Seed para gerar 10 outbox_events para teste do relay Go.
# Não limpa dados existentes. Apenas cria novos registros.

puts "==> Criando dados base..."

company = Company.first_or_create!(name: "Empresa Relay Test")

user = User.first_or_create!(
  company: company,
  email: "admin@relaytest.com"
) do |u|
  u.name = "Admin Relay"
  u.password = "123456"
  u.password_confirmation = "123456"
  u.role = :admin
end

candidate = Candidate.first_or_create!(
  company: company,
  email: "joao.silva@relaytest.com"
) do |c|
  c.name = "João Silva"
  c.phone = "11999999999"
  c.desired_role = "Dev Backend"
end

MINIMAL_PDF = "%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\nxref\n0 1\n" \
              "0000000000 65535 f \ntrailer\n<< /Size 1 /Root 1 0 R >>\nstartxref\n9\n%%EOF"

puts "==> Criando 100 documentos e outbox_events..."

100.times do |i|
  doc = ValidationDocument.new(
    candidate: candidate,
    document_type: :curriculum,
    description: "Documento seed #{i + 1}"
  )

  doc.file.attach(
    io: StringIO.new(MINIMAL_PDF),
    filename: "doc_#{i + 1}.pdf",
    content_type: "application/pdf"
  )

  # garante persistência do blob antes da validação (Rails 7/8 safe)
  doc.file.blob.save! if doc.file.attached? && doc.file.blob&.new_record?

  doc.save!

  OutboxEventRepository.record(
    document: doc,
    user: user,
    event: :created
  )

  puts "    [OK] outbox_event #{i + 1} criado (document_id: #{doc.id})"
end

puts ""
puts "==> Seed finalizado: 100 outbox_events criados."
