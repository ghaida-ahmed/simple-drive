require "fileutils"
require "securerandom"

module Storage
  # Stores each blob as a file under a single root directory.
  class LocalAdapter
    def initialize(root:)
      @root = File.expand_path(root)
    end

    def name = "local"

    def write(key, bytes)
      path = path_for(key)
      FileUtils.mkdir_p(File.dirname(path))
      # Write to a temp file and rename it, so readers never see a partial file.
      tmp = "#{path}.#{SecureRandom.hex(4)}.tmp"
      File.binwrite(tmp, bytes)
      File.rename(tmp, path)
    rescue SystemCallError => e
      FileUtils.rm_f(tmp) if tmp
      raise Error, "local storage write failed: #{e.message}"
    end

    def read(key)
      File.binread(path_for(key))
    rescue Errno::ENOENT
      raise NotFound, "blob not found in local storage"
    rescue SystemCallError => e
      raise Error, "local storage read failed: #{e.message}"
    end

    private

    # Keys are SHA-256 hex digests (Blob.storage_key_for), never the client's id.
    # Files are spread into subfolders by their first two characters.
    def path_for(key)
      raise ArgumentError, "invalid storage key" unless key.match?(/\A[0-9a-f]{64}\z/)
      File.join(@root, key[0, 2], key)
    end
  end
end
