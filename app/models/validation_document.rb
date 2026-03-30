class ValidationDocument < ApplicationRecord
  belongs_to :candidate

  has_many :document_activities, dependent: :destroy

  has_one_attached :file

  validates :candidate, :document_type, :status, presence: true
  validates :file, presence: true

  enum :status, { pending: 0, approved: 1, rejected: 2 }, prefix: true
  enum :document_type, { curriculum: 0, diploma: 1 }, prefix: true
end
