require "fileutils"
require "securerandom"

module Storage
  # Saves each blob as a file under one root directory.
  # The only setting is that directory.
  class LocalAdapter
    def initialize(root:)
      @root = File.expand_path(root)
    end

    def name = "local"

    def write(key, bytes)
      path = path_for(key)
      FileUtils.mkdir_p(File.dirname(path))
      # Write to a temporary file first, then rename it into place,
      # so nobody can ever read a half-written file.
      tmp = "#{path}.#{SecureRandom.hex(4)}.tmp"
      File.binwrite(tmp, bytes)
      File.rename(tmp, path)
    end

    def read(key)
      File.binread(path_for(key))
    rescue Errno::ENOENT
      raise NotFound, "blob not found in local storage"
    end

    private

    # The key is a 64-character hex hash (see Blob.storage_key_for), never the
    # client's id. Files go into subfolders by the first two characters,
    # e.g. <root>/3a/3a7bd3e2...
    def path_for(key)
      raise ArgumentError, "invalid storage key" unless key.match?(/\A[0-9a-f]{64}\z/)
      File.join(@root, key[0, 2], key)
    end
  end
end
