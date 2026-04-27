class AddIndexToOutboxEventsPendingOrder < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :outbox_events,
              [:status, :created_at],
              where: "status = 0",
              name: "idx_outbox_events_pending_order",
              algorithm: :concurrently
  end
end
