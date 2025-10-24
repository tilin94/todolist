FactoryBot.define do
  factory :sync_log do
    operation { :pull }
    resource_type { 'TodoList' }
    resource_id { 1 }
    status { :success }
    error_message { nil }
    metadata { {} }

    trait :pull do
      operation { :pull }
    end

    trait :push do
      operation { :push }
    end

    trait :deletion do
      operation { :deletion }
    end

    trait :success do
      status { :success }
      error_message { nil }
    end

    trait :failed do
      status { :failed }
      error_message { 'Sync operation failed' }
    end

    trait :retrying do
      status { :retrying }
      error_message { 'Retrying after failure' }
    end

    trait :with_metadata do
      metadata { { sync_time: 1.5, records_processed: 10, retry_count: 0 } }
    end

    trait :for_todo_item do
      resource_type { 'TodoItem' }
    end
  end
end
