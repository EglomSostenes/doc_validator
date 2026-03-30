require "rails_helper"

RSpec.describe ApplicationController, type: :controller do
  controller do
    def index
      render plain: "ok"
    end
  end

  let(:company) { create(:company) }
  let(:user) { create(:user, company: company) }

  describe "#current_company" do
    context "quando autenticado" do
      before { sign_in user }

      it "retorna a company do usuário" do
        expect(controller.current_company).to eq(company)
      end
    end

    context "quando não autenticado" do
      it "retorna nil" do
        expect(controller.current_company).to be_nil
      end
    end
  end
end
