require "openssl"
require "digest"

module Storage
  # AWS Signature Version 4, built only with Ruby's standard library.
  # https://docs.aws.amazon.com/AmazonS3/latest/API/sig-v4-header-based-auth.html
  #
  # The four steps:
  #   1. Build a "canonical request": method, path, query, headers, body hash.
  #   2. Build a "string to sign" from the date, scope and hash of step 1.
  #   3. Derive a signing key from the secret key with a chain of HMACs.
  #   4. HMAC the string to sign with that key and put it in the Authorization header.
  class S3Signer
    ALGORITHM = "AWS4-HMAC-SHA256".freeze

    def initialize(access_key:, secret_key:, region:, service: "s3")
      @access_key = access_key
      @secret_key = secret_key
      @region = region
      @service = service
    end

    # Returns the headers to send with the request (including Authorization).
    # `path` must already be URI-encoded. `extra_headers` are signed too.
    def sign(method:, host:, path:, body: "", query: "", extra_headers: {}, time: Time.now.utc)
      amz_date = time.utc.strftime("%Y%m%dT%H%M%SZ") # e.g. 20261206T120000Z
      date = amz_date[0, 8]                          # e.g. 20261206
      payload_hash = Digest::SHA256.hexdigest(body)

      headers = extra_headers.transform_keys { |k| k.to_s.downcase }.merge(
        "host" => host,
        "x-amz-content-sha256" => payload_hash,
        "x-amz-date" => amz_date
      )
      sorted = headers.sort.to_h
      signed_headers = sorted.keys.join(";")
      canonical_headers = sorted.map { |k, v| "#{k}:#{v.to_s.strip}\n" }.join

      # Step 1: canonical request
      canonical_request = [
        method.upcase,
        path,
        query,
        canonical_headers,
        signed_headers,
        payload_hash
      ].join("\n")

      # Step 2: string to sign
      scope = "#{date}/#{@region}/#{@service}/aws4_request"
      string_to_sign = [ALGORITHM, amz_date, scope, Digest::SHA256.hexdigest(canonical_request)].join("\n")

      # Steps 3 and 4: signing key and signature
      signature = OpenSSL::HMAC.hexdigest("SHA256", signing_key(date), string_to_sign)

      headers.merge(
        "authorization" => "#{ALGORITHM} Credential=#{@access_key}/#{scope}, " \
                           "SignedHeaders=#{signed_headers}, Signature=#{signature}"
      )
    end

    private

    def signing_key(date)
      k_date    = hmac("AWS4#{@secret_key}", date)
      k_region  = hmac(k_date, @region)
      k_service = hmac(k_region, @service)
      hmac(k_service, "aws4_request")
    end

    def hmac(key, data)
      OpenSSL::HMAC.digest("SHA256", key, data)
    end
  end
end
