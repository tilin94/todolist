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
class TodoItem < ApplicationRecord
  belongs_to :todo_list

  validates :description, presence: true, length: { maximum: 1000 }

  enum :sync_status, { pending: 'pending', synced: 'synced', failed: 'failed' }, validate: true

  # Items needing sync: pending status OR never synced (regardless of status)
  scope :pending_sync, -> {
    where(sync_status: :pending)
      .or(where(last_synced_at: nil).where.not(sync_status: :pending))
  }
  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :completed, -> { where(completed: true) }
  scope :incomplete, -> { where(completed: false) }

  def destroy
    update(deleted_at: Time.current)
  end

  def mark_synced!
    update!(sync_status: :synced, last_synced_at: Time.current)
  end

  def toggle_completed!
    update!(completed: !completed)
  end
end
