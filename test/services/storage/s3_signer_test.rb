require "test_helper"

class S3SignerTest < ActiveSupport::TestCase
  # The "GET Object" example from the AWS Signature V4 documentation:
  # https://docs.aws.amazon.com/AmazonS3/latest/API/sig-v4-header-based-auth.html
  # If our signer produces AWS's published signature, the algorithm is right.
  test "matches the AWS documentation example signature" do
    signer = Storage::S3Signer.new(
      access_key: "AKIAIOSFODNN7EXAMPLE",
      secret_key: "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY",
      region: "us-east-1"
    )

    headers = signer.sign(
      method: "GET",
      host: "examplebucket.s3.amazonaws.com",
      path: "/test.txt",
      extra_headers: { "Range" => "bytes=0-9" },
      time: Time.utc(2013, 5, 24)
    )

    assert_equal "AWS4-HMAC-SHA256 Credential=AKIAIOSFODNN7EXAMPLE/20130524/us-east-1/s3/aws4_request, " \
                 "SignedHeaders=host;range;x-amz-content-sha256;x-amz-date, " \
                 "Signature=f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41",
                 headers["authorization"]
  end
end
