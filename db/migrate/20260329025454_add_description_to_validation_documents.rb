class AddDescriptionToValidationDocuments < ActiveRecord::Migration[8.1]
  def change
    add_column :validation_documents, :description, :string
  end
end
