require "rails_helper"

RSpec.describe ApplicationController, type: :controller do
  include Rails.application.routes.url_helpers

  controller do
    def index
      render plain: "ok"
    end
  end

  let(:company) { create(:company) }
  let(:user)    { create(:user, company: company) }

  describe "#current_company" do
    context "quando autenticado" do
      before { sign_in user }

      it "retorna a company do usuário" do
        expect(controller.send(:current_company)).to eq(company)
      end
    end

    context "quando não autenticado" do
      it "retorna nil" do
        expect(controller.send(:current_company)).to be_nil
      end
    end
  end

  describe "#record_not_found" do
    controller do
      def index
        raise ActiveRecord::RecordNotFound
      end
    end

    before { sign_in user }

    it "redireciona para root com alerta" do
      get :index
      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("Recurso não encontrado.")
    end
  end

  describe "#require_admin!" do
    controller do
      before_action :require_admin!

      def index
        render plain: "ok"
      end
    end

    context "quando admin" do
      before { sign_in user }

      it "permite o acesso" do
        get :index
        expect(response).to have_http_status(:ok)
      end
    end

    context "quando analyst" do
      let(:analyst) { create(:user, company: company, role: :analyst) }
      before { sign_in analyst }

      it "redireciona para root com alerta" do
        get :index
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("Acesso restrito a administradores.")
      end
    end
  end
end
