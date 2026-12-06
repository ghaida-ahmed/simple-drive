require "digest"

# One row per stored blob: id, size and timestamps. No file contents.
class Blob < ApplicationRecord
  validates :blob_id, presence: true, uniqueness: true
  validates :size, numericality: { greater_than_or_equal_to: 0 }

  # The name the storage adapters use for this blob. It is a SHA-256 hash of
  # the client's id, so an id like "../../etc/passwd" or "a/b.png" can never
  # become a real filesystem path or a strange S3 key.
  def self.storage_key_for(blob_id)
    Digest::SHA256.hexdigest(blob_id)
  end

  def storage_key
    self.class.storage_key_for(blob_id)
  end
end
