class AddNotNullToUsersCompany < ActiveRecord::Migration[8.1]
  def change
    change_column_null :users, :company_id, false
  end
end
