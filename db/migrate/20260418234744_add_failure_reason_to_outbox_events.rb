class AddFailureReasonToOutboxEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :outbox_events, :failure_reason, :string
  end
end
