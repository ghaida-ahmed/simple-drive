require "base64"

# Validates input, stores metadata in the blobs table and delegates the bytes
# to the configured storage adapter.
class BlobService
  class InvalidInput < StandardError; end
  class DuplicateId < StandardError; end
  class NotFound < StandardError; end

  MAX_ID_LENGTH = 1024

  def initialize(storage: Storage.current)
    @storage = storage
  end

  def create(id:, data:)
    validate_id!(id)
    bytes = decode_base64!(data)

    # If the adapter write fails, the metadata row is rolled back.
    Blob.transaction do
      blob = Blob.create!(blob_id: id, size: bytes.bytesize, storage_backend: @storage.name)
      @storage.write(blob.storage_key, bytes)
      blob
    end
  rescue ActiveRecord::RecordNotUnique
    # Concurrent requests with the same id are caught by the unique index.
    raise DuplicateId, "a blob with id #{id.inspect} already exists"
  rescue ActiveRecord::RecordInvalid => e
    raise DuplicateId, "a blob with id #{id.inspect} already exists" if e.record.errors.of_kind?(:blob_id, :taken)
    raise InvalidInput, e.record.errors.full_messages.to_sentence
  end

  # Returns [blob, bytes].
  def find(id)
    validate_id!(id)
    blob = Blob.find_by(blob_id: id)
    raise NotFound, "blob #{id.inspect} not found" unless blob

    [blob, @storage.read(blob.storage_key)]
  rescue Storage::NotFound
    raise NotFound, "blob #{id.inspect} not found"
  end

  private

  def validate_id!(id)
    raise InvalidInput, "\"id\" must be a non-empty string" unless id.is_a?(String) && !id.empty?
    raise InvalidInput, "\"id\" must be at most #{MAX_ID_LENGTH} characters" if id.length > MAX_ID_LENGTH
  end

  # strict_decode64 rejects invalid characters, missing padding and whitespace.
  def decode_base64!(data)
    raise InvalidInput, "\"data\" must be a non-empty Base64 string" unless data.is_a?(String) && !data.empty?
    Base64.strict_decode64(data)
  rescue ArgumentError
    raise InvalidInput, "\"data\" is not valid Base64"
  end
end
