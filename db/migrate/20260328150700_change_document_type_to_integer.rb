class ChangeDocumentTypeToInteger < ActiveRecord::Migration[8.1]
  def change
    remove_column :validation_documents, :document_type, :string
    add_column :validation_documents, :document_type, :integer, default: 0
  end
end
