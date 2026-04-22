require "rails_helper"

RSpec.describe "ValidationDocuments - Approve", type: :request do
  # Incluímos o contexto compartilhado para garantir que o sistema de Outbox
  # esteja ativado, permitindo o enfileiramento do Job no ambiente de CI.
  include_context "com outbox ativado"

  # Centralizamos as dependências para evitar repetição
  let(:company)   { create(:company) }
  let(:admin)     { create(:user, :admin, company: company) }
  let(:analyst)   { create(:user, :analyst, company: company) }
  let(:candidate) { create(:candidate, company: company) }
  let(:document)  { create(:validation_document, :pending, candidate: candidate) }

  # Parâmetros e URL centralizados para o Approve
  let(:url)    { approve_candidate_validation_document_path(candidate, document) }
  let(:params) { { reason: "Documento válido" } }

  describe "POST /approve" do
    context "Autenticação e Autorização" do
      it "redireciona para o login se não houver usuário logado" do
        patch url, params: params
        expect(response).to redirect_to(new_user_session_path)
      end

      it "redireciona analista por falta de permissão" do
        sign_in analyst
        patch url, params: params

        expect(document.reload.status).to eq("pending")
        expect(response).to have_http_status(:redirect)
      end
    end

    context "Como Administrador (Caminho Feliz)" do
      before { sign_in admin }

      it "muda o status do documento, cria auditoria e registra outbox" do
        # Testamos o "fio da meada" completo (Integração)
        # Com o include_context, o matcher enqueue_job funcionará corretamente no CI
        expect {
          patch url, params: params
        }.to change(DocumentActivity, :count).by(1)
         .and change(OutboxEvent, :count).by(1)
         .and enqueue_job(OutboxRelayJob)

        expect(document.reload.status).to eq("approved")
        expect(response).to redirect_to(candidate_validation_documents_path(candidate))

        follow_redirect!
        expect(response.body).to include("Documento aprovado")
      end
    end

    context "Tratamento de Erros (Regras de Negócio)" do
      before { sign_in admin }

      it "exibe alerta quando o documento não está pendente (já aprovado)" do
        # Valida a captura da exception InvalidTransitionError
        document.update!(status: :approved)

        patch url, params: params

        expect(response).to redirect_to(candidate_validation_documents_path(candidate))
        follow_redirect!
        expect(response.body).to include("Documento não pode ser aprovado")
      end

      it "exibe alerta quando o documento está rejeitado" do
        # Valida a captura da exception InvalidTransitionError
        document.update!(status: :rejected)

        patch url, params: params

        expect(response).to redirect_to(candidate_validation_documents_path(candidate))
        follow_redirect!
        expect(response.body).to include("Documento não pode ser aprovado")
      end
    end
  end
end
