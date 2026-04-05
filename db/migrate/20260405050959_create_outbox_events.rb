class CreateOutboxEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :outbox_events do |t|
      t.string :event_type
      t.jsonb :payload
      t.integer :status
      t.datetime :published_at

      t.timestamps
    end
  end
end
