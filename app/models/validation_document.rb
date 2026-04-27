class ValidationDocument < ApplicationRecord
  belongs_to :candidate

  has_many :document_activities, dependent: :destroy

  has_one_attached :file

  validates :candidate, :document_type, :status, presence: true
  validates :file, presence: true
  validate :acceptable_file_type
  validate :acceptable_file_size

  enum :status, { pending: 0, approved: 1, rejected: 2 }, prefix: true
  enum :document_type, { curriculum: 0, diploma: 1 }, prefix: true

  scope :search,    ->(q) { where("description ILIKE ?", "%#{sanitize_sql_like(q)}%") if q.present? }
  scope :by_status, ->(s) { where(status: s) if s.present? }
  scope :by_type,   ->(t) { where(document_type: t) if t.present? }

  def approve!
    with_lock do
      raise ValidationDocuments::InvalidTransitionError, "Document must be pending to be approved" unless status_pending?
      update!(status: :approved)
    end
  end

  def reject!(reason)
    with_lock do
      raise ValidationDocuments::InvalidTransitionError, "Document must be pending to be rejected" unless status_pending?
      raise ValidationDocuments::MissingReasonError, "Reason is required" if reason.blank?
      update!(status: :rejected)
    end
  end

  private

  def acceptable_file_type
    return unless file.attached?

    acceptable_types = %w[application/pdf image/jpeg image/png image/webp]

    unless acceptable_types.include?(file.blob.content_type)
      errors.add(:file, "possui um formato de conteúdo inválido")
    end
  end

  def acceptable_file_size
    return unless file.attached?

    if file.blob.byte_size > 10.megabytes
      errors.add(:file, "é muito grande. O tamanho máximo permitido é 10MB.")
    end
  end
end
