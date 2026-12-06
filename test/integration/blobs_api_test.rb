require "test_helper"

# The same API tests (BlobsApiContract) run three times, once per adapter.

class BlobsApiLocalTest < ActionDispatch::IntegrationTest
  include BlobsApiContract

  setup do
    @root = Dir.mktmpdir("simple-drive-api")
    Storage.current = Storage::LocalAdapter.new(root: @root)
  end

  teardown do
    Storage.current = nil
    FileUtils.remove_entry(@root)
  end
end

class BlobsApiDatabaseTest < ActionDispatch::IntegrationTest
  include BlobsApiContract

  setup { Storage.current = Storage::DatabaseAdapter.new }
  teardown { Storage.current = nil }
end

class BlobsApiS3Test < ActionDispatch::IntegrationTest
  include BlobsApiContract
  include MinioHelper

  setup { Storage.current = minio_adapter! }
  teardown { Storage.current = nil }
end
