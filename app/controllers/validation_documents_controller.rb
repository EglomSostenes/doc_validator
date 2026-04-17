class ValidationDocumentsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_candidate
  before_action :set_document, only: [ :approve, :reject, :activities, :confirm_approve, :confirm_reject ]
  before_action :require_admin!, only: [ :approve, :reject, :confirm_approve, :confirm_reject ]

  def index
    @documents = filter_documents.order(created_at: :desc)
    @total_documents = @documents.count
    @documents = @documents.page(params[:page]).per(10)

    @selected_document = params[:document_id] ? @documents.find(params[:document_id]) : @documents.first
    respond_to do |format|
      format.html
      format.turbo_stream
    end
  end

  def new
    @document = @candidate.validation_documents.new
  end

  def create
    @document = @candidate.validation_documents.new(document_params)

    ValidationDocuments::Create.call(
      candidate: @candidate,
      params: document_params,
      user: current_user
    )

    redirect_to candidate_validation_documents_path(@candidate),
                notice: "Documento enviado com sucesso"
  rescue ActiveRecord::RecordInvalid => e
    @document = e.record
    render :new, status: :unprocessable_content
  end

  def approve
    ValidationDocuments::Approve.call(
      document: @document,
      user: current_user,
      reason: params[:reason]
    )

    redirect_to candidate_validation_documents_path(@candidate),
                notice: "Documento aprovado"
  rescue ValidationDocuments::InvalidTransitionError
    redirect_to candidate_validation_documents_path(@candidate),
                alert: "Documento não pode ser aprovado"
  rescue ActiveRecord::RecordInvalid
    redirect_to candidate_validation_documents_path(@candidate),
                alert: "Erro ao aprovar documento"
  end

  def reject
    ValidationDocuments::Reject.call(
      document: @document,
      user: current_user,
      reason: params[:reason]
    )

    redirect_to candidate_validation_documents_path(@candidate),
                alert: "Documento rejeitado"

  rescue ValidationDocuments::MissingReasonError
    redirect_to candidate_validation_documents_path(@candidate),
                alert: "Motivo da rejeição é obrigatório"

  rescue ValidationDocuments::InvalidTransitionError
    redirect_to candidate_validation_documents_path(@candidate),
                alert: "Documento não pode ser rejeitado"

  rescue ActiveRecord::RecordInvalid
    redirect_to candidate_validation_documents_path(@candidate),
                alert: "Erro ao rejeitar documento"
  end

  def confirm_approve
  end

  def confirm_reject
  end

  def activities
    @activities = @document.document_activities.includes(:user).order(created_at: :desc)
  end

  private

  def set_candidate
    @candidate = current_company.candidates.find(params[:candidate_id])
  end

  def set_document
    @document = @candidate.validation_documents.includes(:candidate).find(params[:id])
  end

  def document_params
    params.require(:validation_document).permit(:document_type, :file, :description)
  end

  def filter_documents
    @candidate.validation_documents
      .includes(:candidate)  # Prevent N+1 queries when commands access candidate data
      .then { |q| params[:q].present?             ? q.where("description LIKE ?", "%#{params[:q]}%") : q }
      .then { |q| params[:status].present?        ? q.where(status: params[:status]) : q }
      .then { |q| params[:document_type].present? ? q.where(document_type: params[:document_type]) : q }
  end
end
