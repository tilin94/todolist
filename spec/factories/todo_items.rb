# == Schema Information
#
# Table name: todo_items
#
#  id             :bigint           not null, primary key
#  completed      :boolean          default(FALSE), not null
#  deleted_at     :datetime
#  description    :text             not null
#  last_synced_at :datetime
#  sync_status    :string           default("pending"), not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  source_id      :string
#  todo_list_id   :bigint           not null
#
# Indexes
#
#  index_todo_items_on_completed                   (completed)
#  index_todo_items_on_deleted_at                  (deleted_at)
#  index_todo_items_on_source_id                   (source_id) UNIQUE WHERE (deleted_at IS NULL)
#  index_todo_items_on_sync_status                 (sync_status)
#  index_todo_items_on_sync_status_and_deleted_at  (sync_status,deleted_at)
#  index_todo_items_on_todo_list_id                (todo_list_id)
#
# Foreign Keys
#
#  fk_rails_...  (todo_list_id => todo_lists.id)
#
FactoryBot.define do
  factory :todo_item do
    todo_list
    sequence(:description) { |n| "Todo item #{n}" }
    completed { false }
    sequence(:source_id) { |n| "item-#{n}" }
    sync_status { :pending }
    last_synced_at { nil }
    deleted_at { nil }

    trait :completed do
      completed { true }
    end

    trait :synced do
      sync_status { :synced }
      last_synced_at { 1.hour.ago }
    end

    trait :deleted do
      deleted_at { Time.current }
    end
  end
end
