module Storage
  # Saves each blob's bytes as a row in the blob_payloads table,
  # separate from the blobs metadata table.
  class DatabaseAdapter
    def name = "database"

    def write(key, bytes)
      BlobPayload.create!(storage_key: key, data: bytes)
    end

    def read(key)
      payload = BlobPayload.find_by(storage_key: key)
      raise NotFound, "blob not found in database storage" unless payload
      payload.data.b
    end
  end
end
