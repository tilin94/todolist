# == Schema Information
#
# Table name: sync_metadata
#
#  id         :bigint           not null, primary key
#  key        :string
#  value      :jsonb
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_sync_metadata_on_key    (key) UNIQUE
#  index_sync_metadata_on_value  (value) USING gin
#
FactoryBot.define do
  factory :sync_metadatum do
    sequence(:key) { |n| "metadata_key_#{n}" }
    value { {} }

    trait :with_string_value do
      value { 'string_value' }
    end

    trait :with_hash_value do
      value { { key1: 'value1', key2: 'value2' } }
    end

    trait :with_array_value do
      value { [1, 2, 3, 4, 5] }
    end

    trait :with_numeric_value do
      value { 42 }
    end

    trait :with_boolean_value do
      value { true }
    end

    trait :circuit_breaker_state do
      key { 'circuit_breaker_state' }
      value { { state: 'closed', failures: 0, last_failure_at: nil } }
    end

    trait :last_sync_timestamp do
      key { 'last_sync_at' }
      value { '2025-10-24T00:00:00Z' }
    end
  end
end
