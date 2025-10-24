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
