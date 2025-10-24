class CreateSyncLogs < ActiveRecord::Migration[7.1]
  def change
    create_table :sync_logs do |t|
      t.string :operation
      t.string :resource_type
      t.integer :resource_id
      t.string :status
      t.text :error_message
      t.jsonb :metadata

      t.timestamps
    end
  end
end
