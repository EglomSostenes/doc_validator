class DocumentActivity < ApplicationRecord
  belongs_to :validation_document
  belongs_to :user

  enum :action, {
    created: "created",
    approved: "approved",
    rejected: "rejected"
  }, prefix: true

  validates :user, :validation_document, :action, presence: true
end
