require "rails_helper"

RSpec.describe ValidationDocumentsController, type: :controller do
  let(:company)   { create(:company) }
  let(:admin)     { create(:user, company: company, role: :admin) }
  let(:analyst)   { create(:user, company: company, role: :analyst) }
  let(:candidate) { create(:candidate, company: company) }
  let(:file)      { fixture_file_upload(Rails.root.join("spec/fixtures/files/test.pdf"), "application/pdf") }

  before { sign_in admin }

  describe "GET #index" do
    let!(:doc1) { create(:validation_document, candidate: candidate, description: "Doc1", created_at: 1.hour.ago) }
    let!(:doc2) { create(:validation_document, candidate: candidate, description: "Doc2") }

    it "atribui todos os documentos da company e seleciona o primeiro" do
      get :index, params: { candidate_id: candidate.id }
      expect(assigns(:documents)).to match_array([ doc1, doc2 ])
      expect(assigns(:selected_document)).to eq(doc2)
      expect(response).to render_template(:index)
    end

    it "seleciona o documento passado por params[:document_id]" do
      get :index, params: { candidate_id: candidate.id, document_id: doc2.id }
      expect(assigns(:selected_document)).to eq(doc2)
    end

    context "com filtro de descrição" do
      it "filtra por descrição" do
        get :index, params: { candidate_id: candidate.id, q: "Doc1" }
        expect(assigns(:documents)).to contain_exactly(doc1)
      end

      it "retorna todos quando q está vazio" do
        get :index, params: { candidate_id: candidate.id, q: "" }
        expect(assigns(:documents)).to match_array([ doc1, doc2 ])
      end
    end

    context "com filtro de status" do
      let!(:approved_doc) { create(:validation_document, candidate: candidate, status: :approved) }

      it "filtra por status pending" do
        get :index, params: { candidate_id: candidate.id, status: "pending" }
        expect(assigns(:documents)).to match_array([ doc1, doc2 ])
        expect(assigns(:documents)).not_to include(approved_doc)
      end

      it "filtra por status approved" do
        get :index, params: { candidate_id: candidate.id, status: "approved" }
        expect(assigns(:documents)).to contain_exactly(approved_doc)
      end
    end

    context "com filtro de document_type" do
      let!(:diploma_doc) { create(:validation_document, candidate: candidate, document_type: :diploma) }

      it "filtra por tipo diploma" do
        get :index, params: { candidate_id: candidate.id, document_type: "diploma" }
        expect(assigns(:documents)).to contain_exactly(diploma_doc)
      end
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
      invalid_doc = ValidationDocument.new
      invalid_doc.valid?
      allow(ValidationDocuments::Create).to receive(:call)
        .and_raise(ValidationDocuments::DocumentInvalid.new(invalid_doc))
      post :create, params: valid_params
      expect(response).to render_template(:new)
      expect(response.status).to eq(422)
    end

    it "exibe mensagem de erro inesperado quando infra falha" do
      allow(ValidationDocuments::Create).to receive(:call)
        .and_raise(ActiveRecord::RecordInvalid.new(DocumentActivity.new))
      post :create, params: valid_params
      expect(response).to render_template(:new)
      expect(flash.now[:alert]).to eq("Ocorreu um erro inesperado. Tente novamente mais tarde.")
    end

    context "quando logado como analyst" do
      before { sign_in analyst }

      it "permite criar documento" do
        expect {
          post :create, params: valid_params
        }.to change { candidate.validation_documents.count }.by(1)
      end
    end
  end

  describe "GET #confirm_approve" do
    let!(:pending_doc) { create(:validation_document, candidate: candidate, status: :pending) }

    context "quando admin" do
      it "renderiza o modal de confirmação" do
        get :confirm_approve, params: { candidate_id: candidate.id, id: pending_doc.id }
        expect(response).to render_template(:confirm_approve)
      end
    end

    context "quando analyst" do
      before { sign_in analyst }

      it "redireciona com alerta de acesso restrito" do
        get :confirm_approve, params: { candidate_id: candidate.id, id: pending_doc.id }
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("Acesso restrito a administradores.")
      end
    end
  end

  describe "GET #confirm_reject" do
    let!(:pending_doc) { create(:validation_document, candidate: candidate, status: :pending) }

    context "quando admin" do
      it "renderiza o modal de confirmação" do
        get :confirm_reject, params: { candidate_id: candidate.id, id: pending_doc.id }
        expect(response).to render_template(:confirm_reject)
      end
    end

    context "quando analyst" do
      before { sign_in analyst }

      it "redireciona com alerta de acesso restrito" do
        get :confirm_reject, params: { candidate_id: candidate.id, id: pending_doc.id }
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("Acesso restrito a administradores.")
      end
    end
  end

  describe "PATCH #approve" do
    let!(:pending_doc)  { create(:validation_document, candidate: candidate, status: :pending) }
    let!(:approved_doc) { create(:validation_document, candidate: candidate, status: :approved) }

    context "quando admin" do
      it "aprova documento pendente com sucesso" do
        patch :approve, params: { candidate_id: candidate.id, id: pending_doc.id, reason: "ok" }
        expect(pending_doc.reload.status).to eq("approved")
        expect(flash[:notice]).to eq("Documento aprovado")
        expect(response).to redirect_to(candidate_validation_documents_path(candidate))
      end

      it "não permite aprovar documento já rejeitado" do
        rejected_doc = create(:validation_document, candidate: candidate, status: :rejected)
        patch :approve, params: { candidate_id: candidate.id, id: rejected_doc.id }
        expect(flash[:alert]).to eq("Documento não pode ser aprovado")
        expect(rejected_doc.reload.status).to eq("rejected")
      end

      it "aprova documento sem reason" do
        patch :approve, params: { candidate_id: candidate.id, id: pending_doc.id }
        expect(pending_doc.reload.status).to eq("approved")
      end
    end

    context "quando analyst" do
      before { sign_in analyst }

      it "redireciona com alerta de acesso restrito" do
        patch :approve, params: { candidate_id: candidate.id, id: pending_doc.id, reason: "ok" }
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("Acesso restrito a administradores.")
        expect(pending_doc.reload.status).to eq("pending")
      end
    end
  end

  describe "PATCH #reject" do
    let!(:pending_doc)  { create(:validation_document, candidate: candidate, status: :pending) }
    let!(:rejected_doc) { create(:validation_document, candidate: candidate, status: :rejected) }

    context "quando admin" do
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
        expect(rejected_doc.reload.status).to eq("rejected")
      end
    end

    context "quando analyst" do
      before { sign_in analyst }

      it "redireciona com alerta de acesso restrito" do
        patch :reject, params: { candidate_id: candidate.id, id: pending_doc.id, reason: "Erro" }
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("Acesso restrito a administradores.")
        expect(pending_doc.reload.status).to eq("pending")
      end
    end
  end

  describe "GET #activities" do
    let!(:pending_doc) { create(:validation_document, candidate: candidate, status: :pending) }
    let!(:activity)    { create(:document_activity, validation_document: pending_doc, user: admin, action: :created) }

    it "atribui as atividades do documento" do
      get :activities, params: { candidate_id: candidate.id, id: pending_doc.id }
      expect(assigns(:activities)).to contain_exactly(activity)
      expect(response).to render_template(:activities)
    end

    it "ordena por created_at descendente" do
      older_activity = create(:document_activity, validation_document: pending_doc, user: admin, action: :approved, created_at: 1.hour.ago)
      get :activities, params: { candidate_id: candidate.id, id: pending_doc.id }
      expect(assigns(:activities).first).to eq(activity)
      expect(assigns(:activities).last).to eq(older_activity)
    end

    context "quando analyst" do
      before { sign_in analyst }

      it "permite visualizar atividades" do
        get :activities, params: { candidate_id: candidate.id, id: pending_doc.id }
        expect(response).to render_template(:activities)
      end
    end
  end
end
