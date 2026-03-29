class CreateCandidates < ActiveRecord::Migration[8.1]
  def change
    create_table :candidates do |t|
      t.string :name
      t.string :email
      t.string :phone
      t.string :desired_role
      t.string :desired_role_normalized
      t.references :company, null: false, foreign_key: true

      t.timestamps
    end
  end
end
