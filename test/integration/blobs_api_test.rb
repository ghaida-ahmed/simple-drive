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
    File.chmod(0o700, @root)
    FileUtils.remove_entry(@root)
  end

  test "storage failure returns 502 and rolls back the metadata" do
    File.chmod(0o500, @root)
    post_blob("unwritable", Base64.strict_encode64("x"))
    assert_response :bad_gateway
    assert_match(/storage backend error/, json["error"])
    assert_equal 0, Blob.count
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
