class CreateTodoLists < ActiveRecord::Migration[7.1]
  def change
    create_table :todo_lists do |t|
      t.string :name, null: false
      t.string :source_id
      t.datetime :last_synced_at
      t.string :sync_status, default: 'pending', null: false
      t.datetime :deleted_at

      t.timestamps
    end

    add_index :todo_lists, :source_id, unique: true, where: "deleted_at IS NULL"
    add_index :todo_lists, :sync_status
    add_index :todo_lists, :deleted_at
    add_index :todo_lists, [:sync_status, :deleted_at]
  end
end
