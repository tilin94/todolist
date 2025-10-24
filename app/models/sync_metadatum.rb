# == Schema Information
#
# Table name: sync_metadata
#
#  id         :bigint           not null, primary key
#  key        :string
#  value      :jsonb
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_sync_metadata_on_key    (key) UNIQUE
#  index_sync_metadata_on_value  (value) USING gin
#
class SyncMetadatum < ApplicationRecord
  validates :key, presence: true, uniqueness: true

  def self.get(key)
    record = find_by(key: key)
    record&.value
  end

  def self.set(key, value)
    record = find_or_initialize_by(key: key)
    record.value = value
    record.save!
    value
  end
end
