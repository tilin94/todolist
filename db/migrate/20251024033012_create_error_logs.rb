class CreateErrorLogs < ActiveRecord::Migration[7.1]
  def change
    create_table :error_logs do |t|
      t.string :error_class
      t.text :error_message
      t.text :backtrace
      t.string :fingerprint
      t.integer :occurrence_count
      t.string :severity
      t.string :status
      t.datetime :last_seen_at
      t.jsonb :context

      t.timestamps
    end
  end
end
