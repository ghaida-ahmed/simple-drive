require "socket"
require "uri"

# S3 tests need a running MinIO server; they are skipped when it is not reachable.
module MinioHelper
  ENDPOINT   = ENV.fetch("S3_TEST_ENDPOINT", ENV.fetch("S3_ENDPOINT", "http://localhost:9000"))
  ACCESS_KEY = ENV.fetch("S3_TEST_ACCESS_KEY", ENV.fetch("S3_ACCESS_KEY", "minioadmin"))
  SECRET_KEY = ENV.fetch("S3_TEST_SECRET_KEY", ENV.fetch("S3_SECRET_KEY", "minioadmin-dummy-secret"))
  BUCKET     = ENV.fetch("S3_TEST_BUCKET", "simple-drive-test")

  def self.available?
    return @available unless @available.nil?
    uri = URI(ENDPOINT)
    Socket.tcp(uri.host, uri.port, connect_timeout: 1).close
    @available = true
  rescue SystemCallError, SocketError, IOError
    @available = false
  end

  def self.adapter
    Storage::S3Adapter.new(endpoint: ENDPOINT, region: "us-east-1", bucket: BUCKET,
                           access_key: ACCESS_KEY, secret_key: SECRET_KEY)
  end

  def minio_adapter!
    skip "NEEDS LOCAL SERVICE: MinIO is not running at #{ENDPOINT} (see README)" unless MinioHelper.available?
    adapter = MinioHelper.adapter
    adapter.create_bucket
    adapter
  end
end
