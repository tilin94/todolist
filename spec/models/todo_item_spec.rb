# == Schema Information
#
# Table name: todo_items
#
#  id             :bigint           not null, primary key
#  completed      :boolean          default(FALSE), not null
#  deleted_at     :datetime
#  description    :text             not null
#  last_synced_at :datetime
#  sync_status    :string           default("pending"), not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  source_id      :string
#  todo_list_id   :bigint           not null
#
# Indexes
#
#  index_todo_items_on_completed                   (completed)
#  index_todo_items_on_deleted_at                  (deleted_at)
#  index_todo_items_on_source_id                   (source_id) UNIQUE WHERE (deleted_at IS NULL)
#  index_todo_items_on_sync_status                 (sync_status)
#  index_todo_items_on_sync_status_and_deleted_at  (sync_status,deleted_at)
#  index_todo_items_on_todo_list_id                (todo_list_id)
#
# Foreign Keys
#
#  fk_rails_...  (todo_list_id => todo_lists.id)
#
require 'rails_helper'

RSpec.describe TodoItem, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:description) }
    it { should belong_to(:todo_list) }
  end

  describe 'associations' do
    it { should belong_to(:todo_list) }
  end

  describe 'enums' do
    it { should define_enum_for(:sync_status).with_values(pending: 'pending', synced: 'synced', failed: 'failed').backed_by_column_of_type(:string) }
  end

  describe 'scopes' do
    describe '.pending_sync' do
      it 'returns items needing sync' do
        list = create(:todo_list)
        pending_item = create(:todo_item, todo_list: list, sync_status: :pending)
        synced_item = create(:todo_item, todo_list: list, sync_status: :synced, last_synced_at: 1.hour.ago)

        expect(TodoItem.pending_sync).to include(pending_item)
        expect(TodoItem.pending_sync).not_to include(synced_item)
      end
    end

    describe '.not_deleted' do
      it 'excludes soft-deleted items' do
        list = create(:todo_list)
        active = create(:todo_item, todo_list: list, deleted_at: nil)
        deleted = create(:todo_item, todo_list: list, deleted_at: Time.current)

        expect(TodoItem.not_deleted).to include(active)
        expect(TodoItem.not_deleted).not_to include(deleted)
      end
    end

    describe '.completed' do
      it 'returns completed items' do
        list = create(:todo_list)
        completed = create(:todo_item, todo_list: list, completed: true)
        incomplete = create(:todo_item, todo_list: list, completed: false)

        expect(TodoItem.completed).to include(completed)
        expect(TodoItem.completed).not_to include(incomplete)
      end
    end

    describe '.incomplete' do
      it 'returns incomplete items' do
        list = create(:todo_list)
        completed = create(:todo_item, todo_list: list, completed: true)
        incomplete = create(:todo_item, todo_list: list, completed: false)

        expect(TodoItem.incomplete).to include(incomplete)
        expect(TodoItem.incomplete).not_to include(completed)
      end
    end
  end

  describe 'soft delete' do
    it 'sets deleted_at timestamp when destroyed' do
      todo_item = create(:todo_item)
      expect(todo_item.deleted_at).to be_nil

      todo_item.destroy

      expect(todo_item.reload.deleted_at).to be_present
    end
  end

  describe '#mark_synced!' do
    it 'updates sync status to synced' do
      todo_item = create(:todo_item, sync_status: :pending)

      todo_item.mark_synced!

      expect(todo_item.reload.sync_status).to eq('synced')
    end

    it 'updates last_synced_at timestamp' do
      todo_item = create(:todo_item, last_synced_at: nil)

      Timecop.freeze do
        todo_item.mark_synced!
        expect(todo_item.reload.last_synced_at).to be_within(1.second).of(Time.current)
      end
    end
  end

  describe '#toggle_completed!' do
    it 'toggles completion status from false to true' do
      todo_item = create(:todo_item, completed: false)

      todo_item.toggle_completed!

      expect(todo_item.reload.completed).to be true
    end

    it 'toggles completion status from true to false' do
      todo_item = create(:todo_item, completed: true)

      todo_item.toggle_completed!

      expect(todo_item.reload.completed).to be false
    end
  end
end
