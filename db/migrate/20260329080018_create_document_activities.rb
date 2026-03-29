class CreateDocumentActivities < ActiveRecord::Migration[8.1]
  def change
    create_table :document_activities do |t|
      t.references :validation_document, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :action
      t.string :reason

      t.timestamps
    end
  end
end
