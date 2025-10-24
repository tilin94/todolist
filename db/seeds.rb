# Seeds for development and testing
# This file should contain all the record creation needed to seed the database

puts "Clearing existing data..."
TodoItem.delete_all
TodoList.delete_all
SyncLog.delete_all
ErrorLog.delete_all
SyncMetadatum.delete_all

puts "Creating TodoLists..."
10.times do |i|
  list = TodoList.create!(
    name: "Todo List #{i + 1}",
    source_id: "external-list-#{i + 1}",
    sync_status: [:pending, :synced, :failed].sample,
    last_synced_at: [nil, 1.hour.ago, 1.day.ago].sample
  )

  # Create 3-7 items per list
  rand(3..7).times do |j|
    TodoItem.create!(
      todo_list: list,
      description: "Task #{j + 1} for #{list.name}",
      source_id: "external-item-#{i}-#{j}",
      completed: [true, false].sample,
      sync_status: [:pending, :synced, :failed].sample,
      last_synced_at: [nil, 30.minutes.ago, 2.hours.ago].sample
    )
  end
end

puts "Creating SyncLogs..."
50.times do |i|
  SyncLog.create!(
    operation: [:pull, :push, :deletion].sample,
    resource_type: ['TodoList', 'TodoItem'].sample,
    resource_id: rand(1..20),
    status: [:success, :failed, :retrying].sample,
    error_message: [nil, 'Connection timeout', 'Invalid response', 'Rate limit exceeded'].sample,
    metadata: {
      sync_time: rand(0.1..5.0).round(2),
      records_processed: rand(1..50),
      retry_count: rand(0..3)
    }
  )
end

puts "Creating ErrorLogs..."
20.times do |i|
  ErrorLog.create!(
    error_class: ['ActiveRecord::RecordNotFound', 'Net::ReadTimeout', 'ArgumentError', 'RuntimeError'].sample,
    error_message: "Error message #{i + 1}",
    backtrace: "app/services/sync_service.rb:#{rand(10..100)}:in `sync'\napp/jobs/sync_job.rb:#{rand(5..50)}:in `perform'",
    occurrence_count: rand(1..50),
    severity: [:low, :medium, :high, :critical].sample,
    status: [:unresolved, :resolved, :ignored].sample,
    last_seen_at: rand(1..48).hours.ago,
    context: {
      user_id: rand(1..100),
      request_path: "/api/v1/#{['todos', 'lists', 'items'].sample}",
      ip_address: "192.168.1.#{rand(1..255)}"
    }
  )
end

puts "Creating SyncMetadata..."
SyncMetadatum.set('last_sync_at', 1.hour.ago.iso8601)
SyncMetadatum.set('circuit_breaker_state', {
  state: 'closed',
  failures: 0,
  last_failure_at: nil
})
SyncMetadatum.set('sync_progress', {
  total: 100,
  completed: 87,
  failed: 3,
  pending: 10
})
SyncMetadatum.set('sync_enabled', true)
SyncMetadatum.set('failure_count', 0)
SyncMetadatum.set('retry_queue', [])

puts "\n=== Seed Summary ==="
puts "TodoLists created: #{TodoList.count}"
puts "TodoItems created: #{TodoItem.count}"
puts "SyncLogs created: #{SyncLog.count}"
puts "ErrorLogs created: #{ErrorLog.count}"
puts "SyncMetadata entries: #{SyncMetadatum.count}"
puts "\n=== Statistics ==="
puts "Pending sync lists: #{TodoList.pending_sync.count}"
puts "Pending sync items: #{TodoItem.pending_sync.count}"
puts "Completed items: #{TodoItem.completed.count}"
puts "Failed syncs: #{SyncLog.failed.count}"
puts "Unresolved errors: #{ErrorLog.unresolved.count}"
puts "Critical errors: #{ErrorLog.critical.count}"
puts "\nSeeds created successfully!"
