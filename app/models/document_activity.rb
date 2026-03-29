class DocumentActivity < ApplicationRecord
  belongs_to :validation_document
  belongs_to :user

  enum :action, { created: "created", approved: "approved", rejected: "rejected" }

  validates :action, presence: true
end
