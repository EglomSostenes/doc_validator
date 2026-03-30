class AddDefaultToValidationDocumentsStatus < ActiveRecord::Migration[8.1]
  def change
    change_column_default :validation_documents, :status, 0
  end
end
