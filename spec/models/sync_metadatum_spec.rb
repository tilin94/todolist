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
require 'rails_helper'

RSpec.describe SyncMetadatum, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:key) }
    it { should validate_uniqueness_of(:key) }
  end

  describe '.get' do
    it 'returns value for existing key' do
      SyncMetadatum.set('last_sync_time', '2025-10-24T00:00:00Z')

      result = SyncMetadatum.get('last_sync_time')

      expect(result).to eq('2025-10-24T00:00:00Z')
    end

    it 'returns nil for non-existent key' do
      result = SyncMetadatum.get('non_existent_key')

      expect(result).to be_nil
    end

    it 'returns hash values correctly' do
      circuit_breaker_state = { failures: 5, last_failure_at: '2025-10-24T00:00:00Z', state: 'open' }
      SyncMetadatum.set('circuit_breaker', circuit_breaker_state)

      result = SyncMetadatum.get('circuit_breaker')

      expect(result).to eq(circuit_breaker_state.stringify_keys)
    end

    it 'returns array values correctly' do
      retry_queue = [1, 2, 3, 4, 5]
      SyncMetadatum.set('retry_queue', retry_queue)

      result = SyncMetadatum.get('retry_queue')

      expect(result).to eq(retry_queue)
    end

    it 'returns numeric values correctly' do
      SyncMetadatum.set('failure_count', 10)

      result = SyncMetadatum.get('failure_count')

      expect(result).to eq(10)
    end

    it 'returns boolean values correctly' do
      SyncMetadatum.set('sync_enabled', true)

      result = SyncMetadatum.get('sync_enabled')

      expect(result).to eq(true)
    end
  end

  describe '.set' do
    it 'creates new metadata entry' do
      expect {
        SyncMetadatum.set('new_key', 'new_value')
      }.to change { SyncMetadatum.count }.by(1)
    end

    it 'updates existing metadata entry' do
      SyncMetadatum.set('update_key', 'initial_value')

      expect {
        SyncMetadatum.set('update_key', 'updated_value')
      }.not_to change { SyncMetadatum.count }

      expect(SyncMetadatum.get('update_key')).to eq('updated_value')
    end

    it 'stores string values' do
      SyncMetadatum.set('string_key', 'string_value')

      expect(SyncMetadatum.get('string_key')).to eq('string_value')
    end

    it 'stores hash values' do
      hash_value = { a: 1, b: 2, c: 3 }
      SyncMetadatum.set('hash_key', hash_value)

      result = SyncMetadatum.get('hash_key')

      expect(result).to eq({ 'a' => 1, 'b' => 2, 'c' => 3 })
    end

    it 'stores array values' do
      array_value = [1, 2, 3]
      SyncMetadatum.set('array_key', array_value)

      expect(SyncMetadatum.get('array_key')).to eq(array_value)
    end

    it 'stores numeric values' do
      SyncMetadatum.set('numeric_key', 42)

      expect(SyncMetadatum.get('numeric_key')).to eq(42)
    end

    it 'stores boolean values' do
      SyncMetadatum.set('bool_key', false)

      expect(SyncMetadatum.get('bool_key')).to eq(false)
    end

    it 'stores nil values' do
      SyncMetadatum.set('nil_key', nil)

      expect(SyncMetadatum.get('nil_key')).to be_nil
    end

    it 'returns the value that was set' do
      result = SyncMetadatum.set('return_test', 'test_value')

      expect(result).to eq('test_value')
    end
  end

  describe 'circuit breaker storage' do
    it 'stores circuit breaker state' do
      state = {
        state: 'open',
        failures: 5,
        last_failure_at: '2025-10-24T00:00:00Z',
        next_retry_at: '2025-10-24T00:05:00Z'
      }

      SyncMetadatum.set('circuit_breaker_state', state)
      result = SyncMetadatum.get('circuit_breaker_state')

      expect(result['state']).to eq('open')
      expect(result['failures']).to eq(5)
    end

    it 'updates circuit breaker state' do
      SyncMetadatum.set('circuit_breaker_state', { state: 'open', failures: 5 })
      SyncMetadatum.set('circuit_breaker_state', { state: 'closed', failures: 0 })

      result = SyncMetadatum.get('circuit_breaker_state')

      expect(result['state']).to eq('closed')
      expect(result['failures']).to eq(0)
    end
  end

  describe 'sync tracking storage' do
    it 'stores last sync timestamp' do
      timestamp = '2025-10-24T00:00:00Z'
      SyncMetadatum.set('last_sync_at', timestamp)

      expect(SyncMetadatum.get('last_sync_at')).to eq(timestamp)
    end

    it 'stores sync progress' do
      progress = { total: 100, completed: 75, failed: 5 }
      SyncMetadatum.set('sync_progress', progress)

      result = SyncMetadatum.get('sync_progress')

      expect(result['total']).to eq(100)
      expect(result['completed']).to eq(75)
      expect(result['failed']).to eq(5)
    end
  end

  describe 'value storage' do
    it 'stores value as JSONB' do
      metadata = create(:sync_metadatum, key: 'test_key', value: { nested: { data: 'value' } })
      metadata.reload

      expect(metadata.value).to eq({ 'nested' => { 'data' => 'value' } })
    end

    it 'handles empty hash' do
      metadata = create(:sync_metadatum, key: 'empty_key', value: {})
      metadata.reload

      expect(metadata.value).to eq({})
    end

    it 'handles nil value' do
      metadata = create(:sync_metadatum, key: 'nil_value_key', value: nil)
      metadata.reload

      expect(metadata.value).to be_nil
    end
  end
end
