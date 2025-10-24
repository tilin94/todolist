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
