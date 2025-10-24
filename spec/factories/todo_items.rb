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
