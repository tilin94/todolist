# == Schema Information
#
# Table name: error_logs
#
#  id               :bigint           not null, primary key
#  backtrace        :text
#  context          :jsonb
#  error_class      :string
#  error_message    :text
#  fingerprint      :string
#  last_seen_at     :datetime
#  occurrence_count :integer
#  severity         :string
#  status           :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
# Indexes
#
#  index_error_logs_on_context              (context) USING gin
#  index_error_logs_on_fingerprint          (fingerprint)
#  index_error_logs_on_last_seen_at         (last_seen_at)
#  index_error_logs_on_severity             (severity)
#  index_error_logs_on_status               (status)
#  index_error_logs_on_status_and_severity  (status,severity)
#
FactoryBot.define do
  factory :error_log do
    sequence(:error_class) { |n| "Error::Class#{n}" }
    sequence(:error_message) { |n| "Error message #{n}" }
    backtrace { "app/controllers/application_controller.rb:10:in `process'\napp/controllers/base_controller.rb:5:in `handle'" }
    sequence(:fingerprint) { |n| "fingerprint-#{n}" }
    occurrence_count { 1 }
    severity { :medium }
    status { :unresolved }
    last_seen_at { Time.current }
    context { {} }

    trait :low do
      severity { :low }
    end

    trait :medium do
      severity { :medium }
    end

    trait :high do
      severity { :high }
    end

    trait :critical do
      severity { :critical }
    end

    trait :unresolved do
      status { :unresolved }
    end

    trait :resolved do
      status { :resolved }
    end

    trait :ignored do
      status { :ignored }
    end

    trait :with_context do
      context { { user_id: 123, request_path: '/api/v1/todos', ip_address: '192.168.1.1' } }
    end

    trait :high_occurrence do
      occurrence_count { 50 }
    end

    trait :without_backtrace do
      backtrace { nil }
    end
  end
end
