class Candidate < ApplicationRecord
  belongs_to :company

  has_many :validation_documents, dependent: :destroy

  before_validation :normalize_role

  validates :company, :name, :email, :phone, :desired_role, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }

  private

  def normalize_role
    return if desired_role.blank?

    normalized = desired_role.strip

    self.desired_role = normalized.titleize
    self.desired_role_normalized = normalized.downcase
  end
end
