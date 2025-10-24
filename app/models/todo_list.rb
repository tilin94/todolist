class TodoList < ApplicationRecord
  has_many :todo_items, dependent: :destroy

  validates :name, presence: true, length: { maximum: 255 }

  enum :sync_status, { pending: 'pending', synced: 'synced', failed: 'failed' }, validate: true

  scope :pending_sync, -> {
    where(sync_status: :pending)
      .or(where(sync_status: :synced).where(last_synced_at: nil))
      .or(where(sync_status: :failed).where(last_synced_at: nil))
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
