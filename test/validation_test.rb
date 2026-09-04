require 'minitest/autorun'
require_relative '../lib/shoutlink_validation'

class ShoutlinkValidationTest < Minitest::Test
  def test_accepts_http_and_https_urls
    assert ShoutlinkValidation.public_url?('https://example.com/path')
    assert ShoutlinkValidation.public_url?('http://localhost:9292/test')
  end

  def test_rejects_non_web_or_malformed_urls
    refute ShoutlinkValidation.public_url?('javascript:alert(1)')
    refute ShoutlinkValidation.public_url?('https:///missing-host')
    refute ShoutlinkValidation.public_url?('not a url')
  end

  def test_accepts_only_versioned_encrypted_envelopes
    envelope = 'shoutlink:v1:c2FsdA:aXY:Y2lwaGVydGV4dA'
    assert ShoutlinkValidation.encrypted_payload?(envelope)
    refute ShoutlinkValidation.encrypted_payload?('https://example.com/')
    refute ShoutlinkValidation.encrypted_payload?('shoutlink:v2:a:b:c')
    refute ShoutlinkValidation.encrypted_payload?('shoutlink:v1:a:b:c!')
  end

  def test_rejects_oversized_encrypted_envelopes
    oversized = 'shoutlink:v1:a:b:' + ('c' * 16_384)
    refute ShoutlinkValidation.encrypted_payload?(oversized)
  end
end
