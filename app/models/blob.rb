require "digest"

# Blob metadata only; the bytes live in the configured storage backend.
class Blob < ApplicationRecord
  validates :blob_id, presence: true, uniqueness: true
  validates :size, numericality: { greater_than_or_equal_to: 0 }

  # Adapters store blobs under SHA-256(id), so client ids such as
  # "../../etc/passwd" never become filesystem paths or raw S3 keys.
  def self.storage_key_for(blob_id)
    Digest::SHA256.hexdigest(blob_id)
  end

  def storage_key
    self.class.storage_key_for(blob_id)
  end
end
