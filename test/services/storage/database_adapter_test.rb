require "test_helper"

class DatabaseAdapterTest < ActiveSupport::TestCase
  include StorageAdapterContract

  attr_reader :adapter

  setup { @adapter = Storage::DatabaseAdapter.new }

  test "bytes go to blob_payloads, and the blobs table has no content column" do
    adapter.write(Blob.storage_key_for("x"), "bytes")
    assert_equal 1, BlobPayload.count
    assert_equal %w[blob_id created_at id size storage_backend updated_at], Blob.column_names.sort
  end

  test "database errors are raised as Storage::Error" do
    # data is NOT NULL, so PostgreSQL rejects this insert
    assert_raises(Storage::Error) { adapter.write(Blob.storage_key_for("null"), nil) }
  end
end
