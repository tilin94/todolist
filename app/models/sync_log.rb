class SyncLog < ApplicationRecord
  validates :operation, presence: true
  validates :resource_type, presence: true
  validates :status, presence: true

  enum :operation, { pull: 'pull', push: 'push', deletion: 'delete' }, validate: true
  enum :status, { success: 'success', failed: 'failed', retrying: 'retrying' }, validate: true

  scope :recent, -> { order(created_at: :desc) }
  scope :failed, -> { where(status: :failed) }
  scope :successful, -> { where(status: :success) }
  scope :for_resource, ->(resource_type, resource_id) {
    where(resource_type: resource_type, resource_id: resource_id)
  }
end
