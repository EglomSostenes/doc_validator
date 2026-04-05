puts "Criando company..."

company = Company.find_or_create_by!(name: "Doc Validator") do |c|
  puts "  -> Company criada: #{c.name}"
end

puts "Criando usuário admin..."

User.find_or_create_by!(email: "admin@docvalidator.com") do |u|
  u.name     = "Administrador"
  u.password = "senha123"
  u.role     = :admin
  u.company  = company
  puts "  -> Usuário criado: #{u.email}"
end

puts "Seeds concluídos!"
