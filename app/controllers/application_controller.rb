class ApplicationController < ActionController::Base
  allow_browser versions: :modern
  stale_when_importmap_changes

  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found

  helper_method :current_company

  private

  def current_company
    current_user&.company
  end

  def record_not_found
    redirect_to root_path, alert: "Recurso não encontrado."
  end

  def require_admin!
    unless current_user&.role_admin?
      redirect_to root_path, alert: "Acesso restrito a administradores."
    end
  end
end
