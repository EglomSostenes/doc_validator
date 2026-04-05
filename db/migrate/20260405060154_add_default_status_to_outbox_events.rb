class AddDefaultStatusToOutboxEvents < ActiveRecord::Migration[8.1]
  def change
    change_column_default :outbox_events, :status, from: nil, to: 0
  end
end
