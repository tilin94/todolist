FactoryBot.define do
  factory :sync_log do
    operation { "MyString" }
    resource_type { "MyString" }
    resource_id { 1 }
    status { "MyString" }
    error_message { "MyText" }
    metadata { "" }
  end
end
