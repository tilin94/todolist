# == Schema Information
#
# Table name: sync_logs
#
#  id            :bigint           not null, primary key
#  error_message :text
#  metadata      :jsonb
#  operation     :string           not null
#  resource_type :string           not null
#  status        :string           default("success"), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  resource_id   :integer
#
# Indexes
#
#  index_sync_logs_on_created_at                     (created_at)
#  index_sync_logs_on_metadata                       (metadata) USING gin
#  index_sync_logs_on_operation                      (operation)
#  index_sync_logs_on_resource_type_and_resource_id  (resource_type,resource_id)
#  index_sync_logs_on_status                         (status)
#
require 'rails_helper'

RSpec.describe SyncLog, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:operation) }
    it { should validate_presence_of(:resource_type) }
    it { should validate_presence_of(:status) }
  end

  describe 'enums' do
    it { should define_enum_for(:operation).with_values(pull: 'pull', push: 'push', deletion: 'delete').backed_by_column_of_type(:string) }
    it { should define_enum_for(:status).with_values(success: 'success', failed: 'failed', retrying: 'retrying').backed_by_column_of_type(:string) }
  end

  describe 'scopes' do
    describe '.recent' do
      it 'returns logs ordered by created_at desc' do
        Timecop.freeze do
          old_log = create(:sync_log, created_at: 2.hours.ago)
          recent_log = create(:sync_log, created_at: 1.hour.ago)
          newest_log = create(:sync_log)

          expect(SyncLog.recent.to_a).to eq([newest_log, recent_log, old_log])
        end
      end
    end

    describe '.failed' do
      it 'returns only failed syncs' do
        failed_log = create(:sync_log, status: :failed)
        success_log = create(:sync_log, status: :success)
        retrying_log = create(:sync_log, status: :retrying)

        expect(SyncLog.failed).to include(failed_log)
        expect(SyncLog.failed).not_to include(success_log)
        expect(SyncLog.failed).not_to include(retrying_log)
      end
    end

    describe '.for_resource' do
      it 'returns logs for specific resource type and id' do
        list_log = create(:sync_log, resource_type: 'TodoList', resource_id: 1)
        item_log = create(:sync_log, resource_type: 'TodoItem', resource_id: 1)
        other_list_log = create(:sync_log, resource_type: 'TodoList', resource_id: 2)

        result = SyncLog.for_resource('TodoList', 1)

        expect(result).to include(list_log)
        expect(result).not_to include(item_log)
        expect(result).not_to include(other_list_log)
      end
    end

    describe '.successful' do
      it 'returns only successful syncs' do
        success_log = create(:sync_log, status: :success)
        failed_log = create(:sync_log, status: :failed)

        expect(SyncLog.successful).to include(success_log)
        expect(SyncLog.successful).not_to include(failed_log)
      end
    end
  end

  describe 'metadata storage' do
    it 'stores metadata as JSONB' do
      log = create(:sync_log, metadata: { sync_time: 1.5, records_processed: 10 })
      log.reload

      expect(log.metadata).to eq({ 'sync_time' => 1.5, 'records_processed' => 10 })
    end

    it 'handles nil metadata' do
      log = create(:sync_log, metadata: nil)
      log.reload

      expect(log.metadata).to be_nil
    end

    it 'handles empty metadata' do
      log = create(:sync_log, metadata: {})
      log.reload

      expect(log.metadata).to eq({})
    end
  end

  describe 'error tracking' do
    it 'stores error message for failed syncs' do
      error_msg = 'Connection timeout after 30 seconds'
      log = create(:sync_log, status: :failed, error_message: error_msg)

      expect(log.error_message).to eq(error_msg)
    end

    it 'allows nil error_message for successful syncs' do
      log = create(:sync_log, status: :success, error_message: nil)

      expect(log.error_message).to be_nil
    end
  end

  describe 'operation types' do
    it 'supports pull operation' do
      log = create(:sync_log, operation: :pull)
      expect(log.pull?).to be true
    end

    it 'supports push operation' do
      log = create(:sync_log, operation: :push)
      expect(log.push?).to be true
    end

    it 'supports deletion operation' do
      log = create(:sync_log, operation: :deletion)
      expect(log.deletion?).to be true
    end
  end

  describe 'status types' do
    it 'supports success status' do
      log = create(:sync_log, status: :success)
      expect(log.success?).to be true
    end

    it 'supports failed status' do
      log = create(:sync_log, status: :failed)
      expect(log.failed?).to be true
    end

    it 'supports retrying status' do
      log = create(:sync_log, status: :retrying)
      expect(log.retrying?).to be true
    end
  end
end
