require "test_helper"

class LocalAdapterTest < ActiveSupport::TestCase
  include StorageAdapterContract

  attr_reader :adapter

  setup do
    @root = Dir.mktmpdir("simple-drive-test")
    @adapter = Storage::LocalAdapter.new(root: @root)
  end

  teardown { FileUtils.remove_entry(@root) }

  test "files are named by hash, never by the client's id" do
    key = Blob.storage_key_for("../../etc/passwd")
    adapter.write(key, "x")

    files = Dir.glob("#{@root}/**/*").select { |f| File.file?(f) }
    assert_equal ["#{@root}/#{key[0, 2]}/#{key}"], files
  end

  test "file system errors are raised as Storage::Error" do
    File.chmod(0o500, @root) # read-only directory
    assert_raises(Storage::Error) { adapter.write(key_for("readonly"), "x") }
  ensure
    File.chmod(0o700, @root)
  end

  test "refuses a key that is not a hash" do
    assert_raises(ArgumentError) { adapter.write("../evil", "x") }
  end
end
