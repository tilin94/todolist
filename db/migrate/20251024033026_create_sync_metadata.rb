class CreateSyncMetadata < ActiveRecord::Migration[7.1]
  def change
    create_table :sync_metadata do |t|
      t.string :key
      t.jsonb :value

      t.timestamps
    end
  end
end
