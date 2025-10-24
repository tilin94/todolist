class CreateSyncMetadata < ActiveRecord::Migration[7.1]
  def change
    create_table :sync_metadata do |t|
      t.string :key, null: false
      t.jsonb :value

      t.timestamps
    end

    add_index :sync_metadata, :key, unique: true
    add_index :sync_metadata, :value, using: :gin
  end
end
