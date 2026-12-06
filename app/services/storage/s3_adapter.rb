require "net/http"
require "uri"

module Storage
  # Talks to any S3-compatible service (AWS S3, MinIO) with plain HTTP:
  #   PUT /<bucket>/<key>  to upload
  #   GET /<bucket>/<key>  to download
  # Every request is signed with AWS Signature V4 (see S3Signer).
  # No AWS SDK or S3 gem is used.
  class S3Adapter
    def initialize(endpoint:, region:, bucket:, access_key:, secret_key:)
      @endpoint = URI(endpoint)
      @bucket = bucket
      @signer = S3Signer.new(access_key: access_key, secret_key: secret_key, region: region)
    end

    def name = "s3"

    def write(key, bytes)
      response = request(Net::HTTP::Put, "/#{@bucket}/#{key}", bytes)
      raise Error, "S3 upload failed: HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)
    end

    def read(key)
      response = request(Net::HTTP::Get, "/#{@bucket}/#{key}")
      return response.body.to_s.b if response.is_a?(Net::HTTPSuccess)
      raise NotFound, "blob not found in S3" if response.code == "404"
      raise Error, "S3 download failed: HTTP #{response.code}"
    end

    # Creates the bucket (used by `bin/rails s3:create_bucket` and the tests).
    # Fine to call when it already exists.
    def create_bucket
      response = request(Net::HTTP::Put, "/#{@bucket}")
      return if response.is_a?(Net::HTTPSuccess)
      return if response.body.to_s.include?("BucketAlreadyOwnedByYou")
      raise Error, "could not create bucket: HTTP #{response.code} #{response.body}"
    end

    private

    # Path-style URLs (http://host:9000/bucket/key) work with MinIO and AWS.
    # Our keys are hex hashes, so the path never needs URL-encoding.
    def request(method_class, path, body = "")
      headers = @signer.sign(method: method_class::METHOD, host: host_header, path: path, body: body)

      req = method_class.new(path)
      headers.each { |name, value| req[name] = value }
      unless body.empty?
        req["content-type"] = "application/octet-stream"
        req.body = body
      end

      Net::HTTP.start(@endpoint.host, @endpoint.port,
                      use_ssl: @endpoint.scheme == "https",
                      open_timeout: 5, read_timeout: 30) do |http|
        http.request(req)
      end
    rescue SystemCallError, Net::OpenTimeout, Net::ReadTimeout, SocketError => e
      raise Error, "S3 is unreachable: #{e.message}"
    end

    # The Host header must be exactly what we sign, e.g. "localhost:9000".
    def host_header
      @endpoint.port == @endpoint.default_port ? @endpoint.host : "#{@endpoint.host}:#{@endpoint.port}"
    end
  end
end
