require "securerandom"

# The same tests, run against every storage adapter.
# A test class includes this module and defines `adapter`.
module StorageAdapterContract
  def key_for(name)
    Blob.storage_key_for("#{name}-#{SecureRandom.hex(8)}")
  end

  def test_round_trips_text
    key = key_for("hello")
    adapter.write(key, "Hello Simple Drive")
    assert_equal "Hello Simple Drive", adapter.read(key)
  end

  def test_round_trips_binary_bytes_exactly
    key = key_for("binary")
    bytes = (0..255).map(&:chr).join.b * 4 + SecureRandom.random_bytes(10_000)
    adapter.write(key, bytes)

    result = adapter.read(key)
    assert_equal Encoding::ASCII_8BIT, result.encoding
    assert_equal bytes, result
  end

  def test_missing_key_raises_not_found
    assert_raises(Storage::NotFound) { adapter.read(key_for("missing")) }
  end
end
