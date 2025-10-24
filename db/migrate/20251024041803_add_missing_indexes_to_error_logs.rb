class AddMissingIndexesToErrorLogs < ActiveRecord::Migration[7.1]
  def change
    add_index :error_logs, :fingerprint
    add_index :error_logs, :severity
    add_index :error_logs, :status
    add_index :error_logs, :last_seen_at
    add_index :error_logs, [:status, :severity]
    add_index :error_logs, :context, using: :gin
  end
end
