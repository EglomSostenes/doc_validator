class CandidatesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_candidate, only: [ :show, :edit, :update ]

  def index
    @candidates = current_company.candidates.includes(:validation_documents)
  end

  def show
  end

  def new
    @candidate = current_company.candidates.new
  end

  def edit
  end

  def update
    if @candidate.update(candidate_params)
      redirect_to @candidate, notice: "Candidato atualizado com sucesso"
    else
      render :edit, status: :unprocessable_content
    end
  end

  def create
    @candidate = current_company.candidates.new(candidate_params)

    if @candidate.save
      redirect_to @candidate
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def set_candidate
    @candidate = current_company.candidates.find(params[:id])
  end

  def candidate_params
    params.require(:candidate).permit(:name, :email, :phone, :desired_role)
  end
end
