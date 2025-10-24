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
