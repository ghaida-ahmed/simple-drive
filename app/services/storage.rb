# Builds the storage adapter selected by STORAGE_BACKEND.
#
# Every adapter implements:
#   write(key, bytes)
#   read(key)  -> bytes, or raises Storage::NotFound
# Any other storage failure is raised as Storage::Error.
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
