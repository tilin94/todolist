class CreateErrorLogs < ActiveRecord::Migration[7.1]
  def change
    create_table :error_logs do |t|
      t.string :error_class, null: false
      t.text :error_message, null: false
      t.text :backtrace
      t.string :fingerprint, null: false
      t.integer :occurrence_count, default: 1, null: false
      t.string :severity, default: 'medium', null: false
      t.string :status, default: 'unresolved', null: false
      t.datetime :last_seen_at, null: false
      t.jsonb :context, default: {}

      t.timestamps
    end

    add_index :error_logs, :fingerprint
    add_index :error_logs, :severity
    add_index :error_logs, :status
    add_index :error_logs, :last_seen_at
    add_index :error_logs, [:status, :severity]
    add_index :error_logs, :context, using: :gin
  end
end
