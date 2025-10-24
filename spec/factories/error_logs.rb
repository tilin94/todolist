FactoryBot.define do
  factory :error_log do
    error_class { "MyString" }
    error_message { "MyText" }
    backtrace { "MyText" }
    fingerprint { "MyString" }
    occurrence_count { 1 }
    severity { "MyString" }
    status { "MyString" }
    last_seen_at { "2025-10-24 03:30:12" }
    context { "" }
  end
end
