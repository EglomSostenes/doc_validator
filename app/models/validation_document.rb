class ValidationDocument < ApplicationRecord
  belongs_to :candidate

  has_many :document_activities, dependent: :destroy

  has_one_attached :file

  validates :candidate, :document_type, :status, presence: true
  validates :file, presence: true
  validate :acceptable_file_type

  enum :status, { pending: 0, approved: 1, rejected: 2 }, prefix: true
  enum :document_type, { curriculum: 0, diploma: 1 }, prefix: true

  private

  def acceptable_file_type
    return unless file.attached?

    acceptable_types = %w[application/pdf image/jpeg image/png image/webp]

    unless acceptable_types.include?(file.content_type)
      errors.add(:file, "deve ser PDF ou imagem (JPG, PNG, WEBP)")
    end
  end
end
