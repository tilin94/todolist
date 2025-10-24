class CreateTodoItems < ActiveRecord::Migration[7.1]
  def change
    create_table :todo_items do |t|
      t.references :todo_list, null: false, foreign_key: true
      t.text :description
      t.boolean :completed
      t.string :source_id
      t.datetime :last_synced_at
      t.string :sync_status
      t.datetime :deleted_at

      t.timestamps
    end
  end
end
