class TodoList < ApplicationRecord
  # Items are not cascade-deleted when list is soft-deleted
  # Items maintain their own lifecycle and can outlive their list
  has_many :todo_items

  validates :name, presence: true, length: { maximum: 255 }

  enum :sync_status, { pending: 'pending', synced: 'synced', failed: 'failed' }, validate: true

  # Items needing sync: pending status OR never synced (regardless of status)
  scope :pending_sync, -> {
    where(sync_status: :pending)
      .or(where(last_synced_at: nil).where.not(sync_status: :pending))
  }
  scope :not_deleted, -> { where(deleted_at: nil) }

  def destroy
    update(deleted_at: Time.current)
  end

  def mark_synced!
    update!(sync_status: :synced, last_synced_at: Time.current)
  end

  def mark_failed!
    update!(sync_status: :failed)
  end
end
