module Billing
  class WebhookVerifier
    class InvalidSignatureError < StandardError; end

    def initialize(provider:, setting:, raw_body:, headers:)
      @provider = provider.to_s
      @setting = setting
      @raw_body = raw_body
      @headers = headers
    end

    def verify!
      case @provider
      when 'stripe'
        Stripe::Webhook.construct_event(@raw_body, @headers['Stripe-Signature'], @setting.webhook_secret)
      when 'paymongo'
        verify_paymongo_signature!
        JSON.parse(@raw_body)
      else
        raise InvalidSignatureError, 'Unsupported webhook provider'
      end
    rescue Stripe::SignatureVerificationError, JSON::ParserError => error
      raise InvalidSignatureError, error.message
    end

    private

    def verify_paymongo_signature!
      header = @headers['Paymongo-Signature'].to_s
      parts = header.split(',').map { |part| part.split('=', 2) }.to_h
      timestamp = parts['t']
      payload = JSON.parse(@raw_body)
      signature_key = payload.dig('data', 'attributes', 'livemode') ? 'li' : 'te'
      provided_signature = parts[signature_key]
      raise InvalidSignatureError, 'Missing Paymongo signature' if timestamp.blank? || provided_signature.blank?

      signed_payload = "#{timestamp}.#{@raw_body}"
      expected_signature = OpenSSL::HMAC.hexdigest('SHA256', @setting.webhook_secret.to_s, signed_payload)
      raise InvalidSignatureError, 'Invalid Paymongo signature' unless ActiveSupport::SecurityUtils.secure_compare(expected_signature, provided_signature)
    end
  end
end