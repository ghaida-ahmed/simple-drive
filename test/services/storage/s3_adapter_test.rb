require "test_helper"

# Real round trips against a local MinIO server over HTTP.
# Skipped (not failed) when MinIO is not running.
class S3AdapterTest < ActiveSupport::TestCase
  include StorageAdapterContract
  include MinioHelper

  attr_reader :adapter

  setup { @adapter = minio_adapter! }

  test "wrong secret key is rejected by MinIO" do
    bad = Storage::S3Adapter.new(endpoint: MinioHelper::ENDPOINT, region: "us-east-1",
                                 bucket: MinioHelper::BUCKET, access_key: MinioHelper::ACCESS_KEY,
                                 secret_key: "wrong-secret")
    error = assert_raises(Storage::Error) { bad.write(key_for("x"), "x") }
    assert_match(/HTTP 403/, error.message)
  end
end
