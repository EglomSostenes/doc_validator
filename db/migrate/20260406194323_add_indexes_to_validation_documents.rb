class AddIndexesToValidationDocuments < ActiveRecord::Migration[8.1]
  def change
    add_index :validation_documents, :status
    add_index :validation_documents, :document_type
    add_index :validation_documents, :candidate_id unless index_exists?(:validation_documents, :candidate_id)
  end
end
