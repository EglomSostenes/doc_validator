class ValidationDocument < ApplicationRecord
  belongs_to :candidate
  has_many :document_activities, dependent: :destroy

  has_one_attached :file

  validates :file, presence: true
  validates :document_type, presence: true

  enum :status, { pending: 0, approved: 1, rejected: 2 }
  enum :document_type, { curriculum: 0, diploma: 1 }

  after_initialize do
    self.status ||= "pending" if new_record?
  end
end
