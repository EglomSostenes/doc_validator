class Candidate < ApplicationRecord
  belongs_to :company
  has_many :validation_documents

  before_validation :normalize_role

  def normalize_role
    return if desired_role.blank?

    self.desired_role = desired_role.strip.titleize
    self.desired_role_normalized = desired_role.downcase.strip
  end
end
