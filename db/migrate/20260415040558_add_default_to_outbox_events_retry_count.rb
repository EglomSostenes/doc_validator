class AddDefaultToOutboxEventsRetryCount < ActiveRecord::Migration[8.1]
  def change
    change_column_default :outbox_events, :retry_count, from: nil, to: 0
    change_column_null :outbox_events, :retry_count, false, 0
  end
end
