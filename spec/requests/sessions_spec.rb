require "rails_helper"

RSpec.describe "Sessions", type: :request do
  let(:company)      { create(:company) }
  let(:user)         { create(:user, company: company) }
  let(:html_headers) { { "Accept" => "text/html" } }

  let(:valid_params)   { { user: { email: user.email, password: "123456" } } }
  let(:invalid_params) { { user: { email: user.email, password: "senha_errada" } } }

  describe "POST /users/sign_in" do
    context "com credenciais válidas" do
      it "autentica e redireciona" do
        post user_session_path, params: valid_params, headers: html_headers
        expect(response).to redirect_to(root_path)
      end
    end

    context "com credenciais inválidas" do
      it "retorna status 422" do
        post user_session_path, params: invalid_params, headers: html_headers
        expect(response.status).to eq(422)
      end
    end

    context "rate limiting por IP" do
      before { Rails.cache.clear }

      it "bloqueia após 5 tentativas no mesmo IP" do
        5.times do
          post user_session_path,
               params: invalid_params,
               headers: html_headers.merge("REMOTE_ADDR" => "1.2.3.4")
        end

        post user_session_path,
             params: invalid_params,
             headers: html_headers.merge("REMOTE_ADDR" => "1.2.3.4")

        expect(response).to redirect_to(new_user_session_path)
        expect(flash[:alert]).to include("Muitas tentativas de login por este IP")
      end

      it "não bloqueia IPs diferentes" do
        5.times do
          post user_session_path,
               params: invalid_params,
               headers: html_headers.merge("REMOTE_ADDR" => "1.2.3.4")
        end

        post user_session_path,
             params: valid_params,
             headers: html_headers.merge("REMOTE_ADDR" => "9.9.9.9")

        expect(response).to redirect_to(root_path)
      end
    end

    context "rate limiting por e-mail" do
      before { Rails.cache.clear }

      it "bloqueia após 10 tentativas para o mesmo e-mail" do
        10.times do |i|
          post user_session_path,
               params: invalid_params,
               headers: html_headers.merge("REMOTE_ADDR" => "10.0.1.#{i + 1}")
        end

        post user_session_path,
             params: invalid_params,
             headers: html_headers.merge("REMOTE_ADDR" => "10.0.1.99")

        expect(response).to redirect_to(new_user_session_path)
        expect(flash[:alert]).to include("Muitas tentativas para este e-mail")
      end

      it "não bloqueia e-mails diferentes" do
        other_user = create(:user, company: company)

        10.times do |i|
          post user_session_path,
               params: invalid_params,
               headers: html_headers.merge("REMOTE_ADDR" => "10.0.2.#{i + 1}")
        end

        post user_session_path,
             params: { user: { email: other_user.email, password: "123456" } },
             headers: html_headers.merge("REMOTE_ADDR" => "10.0.2.99")

        expect(response).to redirect_to(root_path)
      end

      it "trata e-mail case insensitive" do
        10.times do |i|
          post user_session_path,
               params: { user: { email: user.email.upcase, password: "errada" } },
               headers: html_headers.merge("REMOTE_ADDR" => "10.0.3.#{i + 1}")
        end

        post user_session_path,
             params: { user: { email: user.email.downcase, password: "errada" } },
             headers: html_headers.merge("REMOTE_ADDR" => "10.0.3.99")

        expect(response).to redirect_to(new_user_session_path)
        expect(flash[:alert]).to include("Muitas tentativas para este e-mail")
      end
    end
  end
end
