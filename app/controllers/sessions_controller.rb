class SessionsController < Devise::SessionsController
  rate_limit to: 5, within: 1.minute,
             by: -> { request.ip },
             with: -> { redirect_to new_user_session_path, alert: "Muitas tentativas de login por este IP. Tente novamente em 1 minuto." }

  rate_limit to: 10, within: 1.hour,
             by: -> { params.dig(:user, :email).to_s.downcase },
             with: -> { redirect_to new_user_session_path, alert: "Muitas tentativas para este e-mail. Tente novamente em 1 hora." }
end
