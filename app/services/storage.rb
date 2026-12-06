# Picks the storage adapter from configuration.
#
# Every adapter has the same two methods:
#   write(key, bytes)  -> stores the bytes
#   read(key)          -> returns the bytes, or raises Storage::NotFound
#
# Code outside this folder only talks to Storage.current, so switching
# adapters is a configuration change (STORAGE_BACKEND), not a code change.
module Storage
  class Error < StandardError; end
  class NotFound < Error; end

  def self.current
    @current ||= build(ENV.fetch("STORAGE_BACKEND", "local"))
  end

  # Tests use this to swap in a specific adapter.
  def self.current=(adapter)
    @current = adapter
  end

  def self.build(name)
    case name
    when "local"
      Storage::LocalAdapter.new(root: ENV.fetch("LOCAL_STORAGE_PATH", Rails.root.join("storage/blobs").to_s))
    when "database"
      Storage::DatabaseAdapter.new
    when "s3"
      Storage::S3Adapter.new(
        endpoint:   ENV.fetch("S3_ENDPOINT"),
        region:     ENV.fetch("S3_REGION", "us-east-1"),
        bucket:     ENV.fetch("S3_BUCKET"),
        access_key: ENV.fetch("S3_ACCESS_KEY"),
        secret_key: ENV.fetch("S3_SECRET_KEY")
      )
    else
      raise ArgumentError, "Unknown STORAGE_BACKEND #{name.inspect} (use local, database or s3)"
    end
  end
end
