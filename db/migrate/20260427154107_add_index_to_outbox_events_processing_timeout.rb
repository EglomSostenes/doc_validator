class AddIndexToOutboxEventsProcessingTimeout < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!

  def change
    add_index :outbox_events,
              :updated_at,
              where: "status = 3",
              name: "idx_outbox_events_processing_timeout",
              algorithm: :concurrently
  end
end
