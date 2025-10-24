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
