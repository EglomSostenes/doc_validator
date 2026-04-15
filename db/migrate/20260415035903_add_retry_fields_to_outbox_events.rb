class AddRetryFieldsToOutboxEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :outbox_events, :retry_count, :integer
    add_column :outbox_events, :retry_after, :datetime
  end
end
