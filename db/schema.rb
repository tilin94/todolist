# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2025_10_24_041853) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "error_logs", force: :cascade do |t|
    t.string "error_class"
    t.text "error_message"
    t.text "backtrace"
    t.string "fingerprint"
    t.integer "occurrence_count"
    t.string "severity"
    t.string "status"
    t.datetime "last_seen_at"
    t.jsonb "context"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["context"], name: "index_error_logs_on_context", using: :gin
    t.index ["fingerprint"], name: "index_error_logs_on_fingerprint"
    t.index ["last_seen_at"], name: "index_error_logs_on_last_seen_at"
    t.index ["severity"], name: "index_error_logs_on_severity"
    t.index ["status", "severity"], name: "index_error_logs_on_status_and_severity"
    t.index ["status"], name: "index_error_logs_on_status"
  end

  create_table "sync_logs", force: :cascade do |t|
    t.string "operation", null: false
    t.string "resource_type", null: false
    t.integer "resource_id"
    t.string "status", default: "success", null: false
    t.text "error_message"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_sync_logs_on_created_at"
    t.index ["metadata"], name: "index_sync_logs_on_metadata", using: :gin
    t.index ["operation"], name: "index_sync_logs_on_operation"
    t.index ["resource_type", "resource_id"], name: "index_sync_logs_on_resource_type_and_resource_id"
    t.index ["status"], name: "index_sync_logs_on_status"
  end

  create_table "sync_metadata", force: :cascade do |t|
    t.string "key"
    t.jsonb "value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_sync_metadata_on_key", unique: true
    t.index ["value"], name: "index_sync_metadata_on_value", using: :gin
  end

  create_table "todo_items", force: :cascade do |t|
    t.bigint "todo_list_id", null: false
    t.text "description", null: false
    t.boolean "completed", default: false, null: false
    t.string "source_id"
    t.datetime "last_synced_at"
    t.string "sync_status", default: "pending", null: false
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["completed"], name: "index_todo_items_on_completed"
    t.index ["deleted_at"], name: "index_todo_items_on_deleted_at"
    t.index ["source_id"], name: "index_todo_items_on_source_id", unique: true, where: "(deleted_at IS NULL)"
    t.index ["sync_status", "deleted_at"], name: "index_todo_items_on_sync_status_and_deleted_at"
    t.index ["sync_status"], name: "index_todo_items_on_sync_status"
    t.index ["todo_list_id"], name: "index_todo_items_on_todo_list_id"
  end

  create_table "todo_lists", force: :cascade do |t|
    t.string "name", null: false
    t.string "source_id"
    t.datetime "last_synced_at"
    t.string "sync_status", default: "pending", null: false
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["deleted_at"], name: "index_todo_lists_on_deleted_at"
    t.index ["source_id"], name: "index_todo_lists_on_source_id", unique: true, where: "(deleted_at IS NULL)"
    t.index ["sync_status", "deleted_at"], name: "index_todo_lists_on_sync_status_and_deleted_at"
    t.index ["sync_status"], name: "index_todo_lists_on_sync_status"
  end

  add_foreign_key "todo_items", "todo_lists"
end
