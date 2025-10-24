class AddConstraintsAndIndexesToTodoItems < ActiveRecord::Migration[7.1]
  def change
    # Add NOT NULL constraints
    change_column_null :todo_items, :description, false
    change_column_null :todo_items, :completed, false
    change_column_null :todo_items, :sync_status, false

    # Add default values
    change_column_default :todo_items, :completed, from: nil, to: false
    change_column_default :todo_items, :sync_status, from: nil, to: 'pending'

    # Add indexes
    add_index :todo_items, :source_id, unique: true, where: "deleted_at IS NULL"
    add_index :todo_items, :sync_status
    add_index :todo_items, :deleted_at
    add_index :todo_items, [:sync_status, :deleted_at]
    add_index :todo_items, :completed
  end
end
