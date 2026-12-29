# frozen_string_literal: true

require 'net/http'
require 'uri'

class JsonWebToken
  # Every caller sends an ID token, whose audience is the Auth0 client that
  # requested it. The UI and the SSO gem's apps all share this one client.
  AUDIENCE = 'gGZDDRXWMgdEzA5RaWzT8yR0ysvOce0B'

  class << self
    def verify(token)
      JWT.decode(token, nil,
                 true,
                 algorithm: 'RS256',
                 iss: iss,
                 verify_iss: true,
                 aud: audience,
                 verify_aud: true) do |header|
        jwks_hash[header['kid']]
      end
    end

    def jwks_hash
      jwks_raw = Net::HTTP.get URI("#{iss}.well-known/jwks.json")
      jwks_keys = Array(JSON.parse(jwks_raw)['keys'])
      jwks_keys.to_h do |k|
        [
          k['kid'],
          OpenSSL::X509::Certificate.new(
            Base64.decode64(k['x5c'].first)
          ).public_key
        ]
      end
    end

    def iss
      Rails.application.credentials.auth0[:iss]
    end

    def audience
      AUDIENCE
    end
  end
end
