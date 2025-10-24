class AddMissingIndexesToSyncMetadata < ActiveRecord::Migration[7.1]
  def change
    add_index :sync_metadata, :key, unique: true
    add_index :sync_metadata, :value, using: :gin
  end
end
