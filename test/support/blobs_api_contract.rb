require "base64"
require "erb"

# End-to-end HTTP tests for the public API. Each test class includes this
# module and sets Storage.current to a different adapter, proving that the
# API behaves the same no matter where the bytes are stored.
module BlobsApiContract
  TOKEN = "test-token".freeze

  def auth_headers(token = TOKEN)
    { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }
  end

  def post_blob(id, data, headers: auth_headers)
    post "/v1/blobs", params: { id: id, data: data }.to_json, headers: headers
  end

  def get_blob(id, headers: auth_headers)
    get "/v1/blobs/#{ERB::Util.url_encode(id)}", headers: headers
  end

  def json = JSON.parse(response.body)

  # --- Happy path ---

  def test_save_and_retrieve_hello
    post_blob("hello-id", Base64.strict_encode64("Hello"))
    assert_response :created

    get_blob("hello-id")
    assert_response :ok
    assert_equal "hello-id", json["id"]
    assert_equal "SGVsbG8=", json["data"]
    assert_equal "5", json["size"]
    assert_match(/\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z\z/, json["created_at"])
  end

  def test_binary_file_is_preserved_exactly
    bytes = (0..255).map(&:chr).join.b + SecureRandom.random_bytes(50_000)
    post_blob("binary.bin", Base64.strict_encode64(bytes))
    assert_response :created

    get_blob("binary.bin")
    assert_response :ok
    assert_equal bytes, Base64.strict_decode64(json["data"])
    assert_equal bytes.bytesize.to_s, json["size"]
  end

  def test_path_like_id_with_slashes_and_dots
    id = "photos/2026/cat.v1.png"
    post_blob(id, Base64.strict_encode64("meow"))
    assert_response :created

    get "/v1/blobs/photos/2026/cat.v1.png", headers: auth_headers # raw slashes
    assert_response :ok
    assert_equal id, json["id"]
    assert_equal "meow", Base64.strict_decode64(json["data"])

    get_blob(id) # slashes encoded as %2F
    assert_response :ok
    assert_equal id, json["id"]
  end

  def test_path_traversal_id_is_just_an_opaque_string
    id = "../../etc/passwd"
    post_blob(id, Base64.strict_encode64("not a real passwd"))
    assert_response :created

    get_blob(id)
    assert_response :ok
    assert_equal id, json["id"]
    assert_equal "not a real passwd", Base64.strict_decode64(json["data"])
  end

  # --- Errors ---

  def test_rejects_invalid_base64
    ["not base64!!", "SGVsbG8", "SGVs bG8=", "SGVsbG8=\n", ""].each do |bad|
      post_blob("bad-#{bad.hash}", bad)
      assert_response :bad_request, "expected #{bad.inspect} to be rejected"
      assert_includes json["error"], "data"
    end
    assert_equal 0, Blob.count
  end

  def test_rejects_bad_id_and_body
    post_blob(123, Base64.strict_encode64("x"))
    assert_response :bad_request

    post_blob("", Base64.strict_encode64("x"))
    assert_response :bad_request

    post "/v1/blobs", params: "{not json".dup, headers: auth_headers
    assert_response :bad_request
    assert_equal "request body must be valid JSON", json["error"]
  end

  def test_duplicate_id_returns_conflict
    post_blob("dup", Base64.strict_encode64("first"))
    assert_response :created

    post_blob("dup", Base64.strict_encode64("second"))
    assert_response :conflict
    assert_match(/already exists/, json["error"])

    get_blob("dup") # the original data is untouched
    assert_equal "first", Base64.strict_decode64(json["data"])
  end

  def test_missing_blob_returns_not_found
    get_blob("does-not-exist")
    assert_response :not_found
    assert_match(/not found/, json["error"])
  end

  def test_missing_or_bad_token_is_unauthorized
    data = Base64.strict_encode64("x")
    no_auth = { "Content-Type" => "application/json" }
    basic = { "Authorization" => "Basic dXNlcjpwYXNz", "Content-Type" => "application/json" }

    [no_auth, auth_headers("wrong-token"), basic].each do |headers|
      post_blob("auth-test", data, headers: headers)
      assert_response :unauthorized
      assert_equal "missing or invalid Bearer token", json["error"]

      get_blob("auth-test", headers: headers)
      assert_response :unauthorized
    end
    assert_equal 0, Blob.count
  end
end
