class CreateValidationDocuments < ActiveRecord::Migration[8.1]
  def change
    create_table :validation_documents do |t|
      t.references :candidate, null: false, foreign_key: true
      t.integer :status
      t.string :document_type
      t.text :notes

      t.timestamps
    end
  end
end
