class CreateSyncLogs < ActiveRecord::Migration[7.1]
  def change
    create_table :sync_logs do |t|
      t.string :operation, null: false
      t.string :resource_type, null: false
      t.integer :resource_id
      t.string :status, null: false, default: 'success'
      t.text :error_message
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :sync_logs, :operation
    add_index :sync_logs, :status
    add_index :sync_logs, [:resource_type, :resource_id]
    add_index :sync_logs, :created_at
    add_index :sync_logs, :metadata, using: :gin
  end
end
