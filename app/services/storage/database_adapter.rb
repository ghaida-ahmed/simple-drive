module Storage
  # Stores blob bytes in the blob_payloads table, separate from blob metadata.
  class DatabaseAdapter
    def name = "database"

    def write(key, bytes)
      BlobPayload.create!(storage_key: key, data: bytes)
    rescue ActiveRecord::ActiveRecordError => e
      raise Error, "database storage write failed: #{e.message}"
    end

    def read(key)
      payload = BlobPayload.find_by(storage_key: key)
      raise NotFound, "blob not found in database storage" unless payload
      payload.data.b
    rescue ActiveRecord::ActiveRecordError => e
      raise Error, "database storage read failed: #{e.message}"
    end
  end
end
