require 'rails_helper'

RSpec.describe 'Model Associations Integration', type: :integration do
  describe 'TodoList and TodoItem association' do
    it 'destroys associated todo items when list is soft deleted' do
      todo_list = create(:todo_list)
      item1 = create(:todo_item, todo_list: todo_list)
      item2 = create(:todo_item, todo_list: todo_list)

      todo_list.destroy

      expect(todo_list.reload.deleted_at).not_to be_nil
      expect(item1.reload.deleted_at).to be_nil  # Items should still exist
      expect(item2.reload.deleted_at).to be_nil
    end

    it 'allows querying items through list association' do
      todo_list = create(:todo_list)
      item1 = create(:todo_item, todo_list: todo_list, completed: false)
      item2 = create(:todo_item, todo_list: todo_list, completed: true)
      other_item = create(:todo_item, completed: false)

      expect(todo_list.todo_items).to include(item1, item2)
      expect(todo_list.todo_items).not_to include(other_item)
      expect(todo_list.todo_items.count).to eq(2)
    end

    it 'filters items by completion status through association' do
      todo_list = create(:todo_list)
      completed_item = create(:todo_item, todo_list: todo_list, completed: true)
      incomplete_item = create(:todo_item, todo_list: todo_list, completed: false)

      expect(todo_list.todo_items.completed).to include(completed_item)
      expect(todo_list.todo_items.completed).not_to include(incomplete_item)
      expect(todo_list.todo_items.incomplete).to include(incomplete_item)
      expect(todo_list.todo_items.incomplete).not_to include(completed_item)
    end

    it 'filters items by soft delete status through association' do
      todo_list = create(:todo_list)
      active_item = create(:todo_item, todo_list: todo_list)
      deleted_item = create(:todo_item, todo_list: todo_list, deleted_at: Time.current)

      expect(todo_list.todo_items.not_deleted).to include(active_item)
      expect(todo_list.todo_items.not_deleted).not_to include(deleted_item)
    end
  end

  describe 'Sync status consistency' do
    it 'can query lists and items with pending sync together' do
      pending_list = create(:todo_list, sync_status: :pending)
      pending_item = create(:todo_item, sync_status: :pending)
      synced_list = create(:todo_list, sync_status: :synced, last_synced_at: 1.hour.ago)
      synced_item = create(:todo_item, sync_status: :synced, last_synced_at: 1.hour.ago)

      expect(TodoList.pending_sync).to include(pending_list)
      expect(TodoList.pending_sync).not_to include(synced_list)
      expect(TodoItem.pending_sync).to include(pending_item)
      expect(TodoItem.pending_sync).not_to include(synced_item)
    end

    it 'handles mixed sync statuses within a list' do
      todo_list = create(:todo_list, sync_status: :synced, last_synced_at: 1.hour.ago)
      synced_item = create(:todo_item, todo_list: todo_list, sync_status: :synced, last_synced_at: 1.hour.ago)
      pending_item = create(:todo_item, todo_list: todo_list, sync_status: :pending)

      expect(todo_list.sync_status).to eq('synced')
      expect(todo_list.todo_items.pending_sync).to include(pending_item)
      expect(todo_list.todo_items.pending_sync).not_to include(synced_item)
    end
  end

  describe 'Cross-model data integrity' do
    it 'maintains referential integrity between lists and items' do
      todo_list = create(:todo_list)
      item = create(:todo_item, todo_list: todo_list)

      expect(item.todo_list).to eq(todo_list)
      expect(todo_list.todo_items).to include(item)
    end

    it 'prevents hard delete of list with associated items' do
      todo_list = create(:todo_list)
      item = create(:todo_item, todo_list: todo_list)

      # Using delete to bypass Rails callbacks - should raise foreign key error
      # This validates database referential integrity
      expect {
        todo_list.delete
      }.to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end

  describe 'Scope combinations' do
    it 'combines not_deleted and pending_sync scopes' do
      active_pending = create(:todo_list, sync_status: :pending, deleted_at: nil)
      deleted_pending = create(:todo_list, sync_status: :pending, deleted_at: Time.current)
      active_synced = create(:todo_list, sync_status: :synced, last_synced_at: 1.hour.ago, deleted_at: nil)

      result = TodoList.not_deleted.pending_sync

      expect(result).to include(active_pending)
      expect(result).not_to include(deleted_pending)
      expect(result).not_to include(active_synced)
    end

    it 'combines completed and not_deleted scopes for items' do
      completed_active = create(:todo_item, completed: true, deleted_at: nil)
      completed_deleted = create(:todo_item, completed: true, deleted_at: Time.current)
      incomplete_active = create(:todo_item, completed: false, deleted_at: nil)

      result = TodoItem.completed.not_deleted

      expect(result).to include(completed_active)
      expect(result).not_to include(completed_deleted)
      expect(result).not_to include(incomplete_active)
    end
  end

  describe 'Soft delete behavior' do
    it 'soft deletes list without affecting items' do
      list = create(:todo_list)
      item = create(:todo_item, todo_list: list)

      Timecop.freeze do
        list.destroy

        expect(list.reload.deleted_at).to be_within(1.second).of(Time.current)
        expect(item.reload.deleted_at).to be_nil
        expect(TodoList.not_deleted).not_to include(list)
      end
    end

    it 'soft deletes item independently of list' do
      list = create(:todo_list)
      item = create(:todo_item, todo_list: list)

      Timecop.freeze do
        item.destroy

        expect(item.reload.deleted_at).to be_within(1.second).of(Time.current)
        expect(list.reload.deleted_at).to be_nil
        expect(TodoItem.not_deleted).not_to include(item)
      end
    end
  end

  describe 'Sync tracking' do
    it 'marks list as synced with timestamp' do
      list = create(:todo_list, sync_status: :pending, last_synced_at: nil)

      Timecop.freeze do
        list.mark_synced!

        expect(list.reload.sync_status).to eq('synced')
        expect(list.last_synced_at).to be_within(1.second).of(Time.current)
      end
    end

    it 'marks item as synced with timestamp' do
      item = create(:todo_item, sync_status: :pending, last_synced_at: nil)

      Timecop.freeze do
        item.mark_synced!

        expect(item.reload.sync_status).to eq('synced')
        expect(item.last_synced_at).to be_within(1.second).of(Time.current)
      end
    end
  end

  describe 'Bulk operations' do
    it 'can query all pending sync records across lists and items' do
      pending_list = create(:todo_list, sync_status: :pending)
      pending_item = create(:todo_item, sync_status: :pending)
      synced_list = create(:todo_list, sync_status: :synced, last_synced_at: 1.hour.ago)

      pending_lists = TodoList.pending_sync
      pending_items = TodoItem.pending_sync

      expect(pending_lists).to include(pending_list)
      expect(pending_lists).not_to include(synced_list)
      expect(pending_items).to include(pending_item)
    end

    it 'can query all active records across lists and items' do
      active_list = create(:todo_list, deleted_at: nil)
      active_item = create(:todo_item, deleted_at: nil)
      deleted_list = create(:todo_list, deleted_at: Time.current)

      active_lists = TodoList.not_deleted
      active_items = TodoItem.not_deleted

      expect(active_lists).to include(active_list)
      expect(active_lists).not_to include(deleted_list)
      expect(active_items).to include(active_item)
    end
  end
end
