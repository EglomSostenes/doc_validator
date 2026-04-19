class AddInfrastructureRetryFieldsToOutboxEvents < ActiveRecord::Migration[8.0]
  def change
    add_column :outbox_events, :infrastructure_retry_count, :integer, default: 0, null: false
    add_column :outbox_events, :infrastructure_retry_after, :datetime
  end
end
