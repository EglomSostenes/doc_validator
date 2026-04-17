require "rails_helper"

RSpec.describe CandidatesController, type: :controller do
  let(:company) { create(:company) }
  let(:user) { create(:user, company: company) }
  let!(:candidate) { create(:candidate, company: company) }

  before { sign_in user }

  describe "GET #index" do
    it "atribui todos os candidatos da company" do
      get :index
      expect(assigns(:candidates)).to match_array(company.candidates)
    end

    it "renderiza o template index" do
      get :index
      expect(response).to render_template(:index)
    end
  end

  describe "GET #show" do
    it "atribui o candidato correto" do
      get :show, params: { id: candidate.id }
      expect(assigns(:candidate)).to eq(candidate)
    end

    it "renderiza o template show" do
      get :show, params: { id: candidate.id }
      expect(response).to render_template(:show)
    end
  end

  describe "GET #new" do
    it "atribui um novo candidato" do
      get :new
      expect(assigns(:candidate)).to be_a_new(Candidate)
    end

    it "renderiza o template new" do
      get :new
      expect(response).to render_template(:new)
    end
  end

  describe "POST #create" do
    context "com parâmetros válidos" do
      let(:valid_params) do
        { candidate: { name: "Fulano", email: "fulano@test.com", phone: "1234", desired_role: "Analyst" } }
      end

      it "cria um candidato" do
        expect {
          post :create, params: valid_params
        }.to change(Candidate, :count).by(1)
      end

      it "redireciona para show" do
        post :create, params: valid_params
        expect(response).to redirect_to(Candidate.last)
      end
    end

    context "com parâmetros inválidos" do
      let(:invalid_params) do
        { candidate: { name: "", email: "", phone: "", desired_role: "" } }
      end

      it "não cria candidato" do
        expect {
          post :create, params: invalid_params
        }.not_to change(Candidate, :count)
      end

      it "renderiza new com status 422" do
        post :create, params: invalid_params
        expect(response).to render_template(:new)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe "GET #edit" do
    it "atribui o candidato correto" do
      get :edit, params: { id: candidate.id }
      expect(assigns(:candidate)).to eq(candidate)
    end

    it "renderiza o template edit" do
      get :edit, params: { id: candidate.id }
      expect(response).to render_template(:edit)
    end
  end

  describe "PATCH #update" do
    context "com parâmetros válidos" do
      let(:valid_params) do
        { id: candidate.id, candidate: { name: "Nome Atualizado", email: candidate.email, phone: candidate.phone, desired_role: "Developer" } }
      end

      it "atualiza o candidato" do
        patch :update, params: valid_params
        expect(candidate.reload.name).to eq("Nome Atualizado")
      end

      it "redireciona para show com notice" do
        patch :update, params: valid_params
        expect(response).to redirect_to(candidate)
        expect(flash[:notice]).to eq("Candidato atualizado com sucesso")
      end
    end

    context "com parâmetros inválidos" do
      let(:invalid_params) do
        { id: candidate.id, candidate: { name: "", email: "", phone: "", desired_role: "" } }
      end

      it "não atualiza o candidato" do
        patch :update, params: invalid_params
        expect(candidate.reload.name).not_to eq("")
      end

      it "renderiza edit com status 422" do
        patch :update, params: invalid_params
        expect(response).to render_template(:edit)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe "autenticação" do
    it "redireciona se não estiver logado" do
      sign_out user
      get :index
      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
