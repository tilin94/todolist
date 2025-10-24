# == Schema Information
#
# Table name: todo_lists
#
#  id             :bigint           not null, primary key
#  deleted_at     :datetime
#  last_synced_at :datetime
#  name           :string           not null
#  sync_status    :string           default("pending"), not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  source_id      :string
#
# Indexes
#
#  index_todo_lists_on_deleted_at                  (deleted_at)
#  index_todo_lists_on_source_id                   (source_id) UNIQUE WHERE (deleted_at IS NULL)
#  index_todo_lists_on_sync_status                 (sync_status)
#  index_todo_lists_on_sync_status_and_deleted_at  (sync_status,deleted_at)
#
require 'rails_helper'

RSpec.describe TodoList, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_length_of(:name).is_at_most(255) }
  end

  describe 'associations' do
    # Items are not cascade-deleted; they maintain their own lifecycle
    it { should have_many(:todo_items) }
  end

  describe 'enums' do
    it { should define_enum_for(:sync_status).with_values(pending: 'pending', synced: 'synced', failed: 'failed').backed_by_column_of_type(:string) }
  end

  describe 'scopes' do
    describe '.pending_sync' do
      it 'returns records with pending sync status' do
        pending_list = create(:todo_list, sync_status: :pending)
        synced_list = create(:todo_list, sync_status: :synced, last_synced_at: 1.hour.ago)

        expect(TodoList.pending_sync).to include(pending_list)
        expect(TodoList.pending_sync).not_to include(synced_list)
      end

      it 'returns records never synced (last_synced_at null)' do
        never_synced = create(:todo_list, last_synced_at: nil, sync_status: :synced)
        synced = create(:todo_list, last_synced_at: 1.hour.ago, sync_status: :synced)

        expect(TodoList.pending_sync).to include(never_synced)
        expect(TodoList.pending_sync).not_to include(synced)
      end
    end

    describe '.not_deleted' do
      it 'excludes soft-deleted records' do
        active = create(:todo_list, deleted_at: nil)
        deleted = create(:todo_list, deleted_at: Time.current)

        expect(TodoList.not_deleted).to include(active)
        expect(TodoList.not_deleted).not_to include(deleted)
      end

      it 'includes active records' do
        active1 = create(:todo_list)
        active2 = create(:todo_list)

        expect(TodoList.not_deleted).to include(active1, active2)
      end
    end
  end

  describe 'soft delete' do
    it 'sets deleted_at timestamp when destroyed' do
      todo_list = create(:todo_list)
      expect(todo_list.deleted_at).to be_nil

      todo_list.destroy

      expect(todo_list.reload.deleted_at).to be_present
    end

    it 'does not actually delete the record from database' do
      todo_list = create(:todo_list)
      todo_list_id = todo_list.id

      todo_list.destroy

      expect(TodoList.unscoped.find(todo_list_id)).to be_present
    end
  end

  describe '#mark_synced!' do
    it 'updates sync status to synced' do
      todo_list = create(:todo_list, sync_status: :pending)

      todo_list.mark_synced!

      expect(todo_list.reload.sync_status).to eq('synced')
    end

    it 'updates last_synced_at timestamp' do
      todo_list = create(:todo_list, last_synced_at: nil)

      Timecop.freeze do
        todo_list.mark_synced!
        expect(todo_list.reload.last_synced_at).to be_within(1.second).of(Time.current)
      end
    end
  end

  describe '#mark_failed!' do
    it 'updates sync status to failed' do
      todo_list = create(:todo_list, sync_status: :pending)

      todo_list.mark_failed!

      expect(todo_list.reload.sync_status).to eq('failed')
    end
  end
end
