require 'uri'

module ShoutlinkValidation
  ENCRYPTED_PAYLOAD = /\Ashoutlink:v1:[A-Za-z0-9_-]+:[A-Za-z0-9_-]+:[A-Za-z0-9_-]+\z/
  MAX_ENCRYPTED_PAYLOAD_BYTES = 16_384

  def self.public_url?(value)
    uri = URI.parse(value.to_s)
    %w[http https].include?(uri.scheme) && !uri.host.to_s.empty?
  rescue URI::InvalidURIError
    false
  end

  def self.encrypted_payload?(value)
    text = value.to_s
    text.bytesize <= MAX_ENCRYPTED_PAYLOAD_BYTES && !!(ENCRYPTED_PAYLOAD =~ text)
  end
end
