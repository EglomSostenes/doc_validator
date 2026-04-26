require 'rails_helper'

RSpec.describe "Database Triggers", type: :model do
  # Se você não quiser configurar o FactoryBot globalmente, 
  # pode usar FactoryBot.create ou apenas ValidationDocument.create
  let(:document) { FactoryBot.create(:validation_document) }

  it "impede transição inválida direto no banco (proteção da trigger)" do
    # Forçamos o estado inicial para approved (1) via update_column 
    # para garantir que estamos testando a transição a partir de um estado final
    document.update_column(:status, 1) 

    expect {
      # update_column pula o Rails e bate direto no Postgres
      document.update_column(:status, 2) # tenta mudar para rejected (2)
    }.to raise_error(ActiveRecord::StatementInvalid, /Transição de status inválida/)
  end

  it "permite transição válida (pending para approved)" do
    doc_pending = FactoryBot.create(:validation_document, status: :pending)
    
    expect {
      doc_pending.update_column(:status, 1)
    }.not_to raise_error
    
    expect(doc_pending.reload.status).to eq("approved")
  end
end
