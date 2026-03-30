# spec/controllers/validation_documents_controller_spec.rb
require "rails_helper"

RSpec.describe ValidationDocumentsController, type: :controller do
  let(:company) { create(:company) }
  let(:user) { create(:user, company: company) }
  let(:candidate) { create(:candidate, company: company) }

  before { sign_in user }

  let(:file) { fixture_file_upload(Rails.root.join("spec/fixtures/files/test.pdf"), "application/pdf") }

  describe "GET #index" do
    let!(:doc1) { create(:validation_document, candidate: candidate, description: "Doc1", created_at: 1.hour.ago) }
    let!(:doc2) { create(:validation_document, candidate: candidate, description: "Doc2") }

    it "atribui todos os documentos da company e seleciona o primeiro" do
      get :index, params: { candidate_id: candidate.id }
      expect(assigns(:documents)).to match_array([ doc1, doc2 ])
      expect(assigns(:selected_document)).to eq(doc2) # seleciona o mais recente
      expect(response).to render_template(:index)
    end

    it "seleciona o documento passado por params[:document_id]" do
      get :index, params: { candidate_id: candidate.id, document_id: doc2.id }
      expect(assigns(:selected_document)).to eq(doc2)
    end
  end

  describe "GET #new" do
    it "atribui um novo documento" do
      get :new, params: { candidate_id: candidate.id }
      expect(assigns(:document)).to be_a_new(ValidationDocument)
      expect(response).to render_template(:new)
    end
  end

  describe "POST #create" do
    let(:valid_params) do
      { candidate_id: candidate.id, validation_document: { document_type: :curriculum, description: "Doc", file: file } }
    end

    it "cria documento com sucesso" do
      expect {
        post :create, params: valid_params
      }.to change { candidate.validation_documents.count }.by(1)
      expect(flash[:notice]).to eq("Documento enviado com sucesso")
      expect(response).to redirect_to(candidate_validation_documents_path(candidate))
    end

    it "falha ao criar documento inválido" do
      allow(ValidationDocuments::Create).to receive(:call).and_raise(ActiveRecord::RecordInvalid.new(ValidationDocument.new))
      post :create, params: valid_params
      expect(flash[:alert]).to eq("Erro ao enviar documento")
      expect(response).to redirect_to(new_candidate_validation_document_path(candidate))
    end
  end

  describe "PATCH #approve" do
    let!(:pending_doc) { create(:validation_document, candidate: candidate, status: :pending) }
    let!(:approved_doc) { create(:validation_document, candidate: candidate, status: :approved) }

    it "aprova documento pendente com sucesso" do
      patch :approve, params: { candidate_id: candidate.id, id: pending_doc.id, reason: "ok" }
      expect(pending_doc.reload.status).to eq("approved")
      expect(flash[:notice]).to eq("Documento aprovado")
      expect(response).to redirect_to(candidate_validation_documents_path(candidate))
    end

    it "não permite aprovar documento já aprovado" do
      allow(ValidationDocuments::Approve).to receive(:call).and_raise(ActiveRecord::RecordInvalid.new(ValidationDocument.new))
      patch :approve, params: { candidate_id: candidate.id, id: approved_doc.id, reason: "ok" }
      expect(flash[:alert]).to eq("Erro ao aprovar documento")
      expect(response).to redirect_to(candidate_validation_documents_path(candidate))
      expect(approved_doc.reload.status).to eq("approved")
    end
  end

  describe "PATCH #reject" do
    let!(:pending_doc) { create(:validation_document, candidate: candidate, status: :pending) }
    let!(:rejected_doc) { create(:validation_document, candidate: candidate, status: :rejected) }

    it "rejeita documento pendente com sucesso" do
      patch :reject, params: { candidate_id: candidate.id, id: pending_doc.id, reason: "Erro no arquivo" }
      expect(pending_doc.reload.status).to eq("rejected")
      expect(flash[:alert]).to eq("Documento rejeitado")
      expect(response).to redirect_to(candidate_validation_documents_path(candidate))
    end

    it "não permite rejeitar sem motivo" do
      patch :reject, params: { candidate_id: candidate.id, id: pending_doc.id }
      expect(flash[:alert]).to eq("Motivo da rejeição é obrigatório")
      expect(response).to redirect_to(candidate_validation_documents_path(candidate))
    end

    it "não permite rejeitar documento já rejeitado" do
      patch :reject, params: { candidate_id: candidate.id, id: rejected_doc.id, reason: "ok" }
      expect(flash[:alert]).to eq("Documento não pode ser rejeitado")
      expect(response).to redirect_to(candidate_validation_documents_path(candidate))
      expect(rejected_doc.reload.status).to eq("rejected")
    end
  end
end
