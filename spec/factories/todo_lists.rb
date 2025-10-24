# == Schema Information
#
# Table name: todo_lists
#
#  id             :bigint           not null, primary key
#  deleted_at     :datetime
#  last_synced_at :datetime
#  name           :string           not null
#  sync_status    :string           default("pending"), not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  source_id      :string
#
# Indexes
#
#  index_todo_lists_on_deleted_at                  (deleted_at)
#  index_todo_lists_on_source_id                   (source_id) UNIQUE WHERE (deleted_at IS NULL)
#  index_todo_lists_on_sync_status                 (sync_status)
#  index_todo_lists_on_sync_status_and_deleted_at  (sync_status,deleted_at)
#
FactoryBot.define do
  factory :todo_list do
    sequence(:name) { |n| "Todo List #{n}" }
    sequence(:source_id) { |n| "external-#{n}" }
    sync_status { :pending }
    last_synced_at { nil }
    deleted_at { nil }

    trait :synced do
      sync_status { :synced }
      last_synced_at { 1.hour.ago }
    end

    trait :failed do
      sync_status { :failed }
    end

    trait :deleted do
      deleted_at { Time.current }
    end

    trait :with_items do
      after(:create) do |todo_list|
        create_list(:todo_item, 3, todo_list: todo_list)
      end
    end
  end
end
