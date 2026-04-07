module Certificates
  class ProviderClient
    class ProviderError < StandardError; end

    DEFAULT_BASE_URL = 'https://certificates.example.test'.freeze

    def initialize(base_url: ENV.fetch('CERTIFICATE_PROVIDER_BASE_URL', DEFAULT_BASE_URL), api_key: ENV['CERTIFICATE_PROVIDER_API_KEY'], connection: nil)
      @api_key = api_key
      @connection = connection || Faraday.new(url: base_url) do |faraday|
        faraday.request :json
        faraday.response :json, content_type: /json/
      end
    end

    def issue_certificate(user:, course:, certificate_uid:, metadata: {})
      response = @connection.post('/api/v1/certificates') do |request|
        request.headers['Authorization'] = "Bearer #{@api_key}" if @api_key.present?
        request.body = {
          certificate: {
            uid: certificate_uid,
            student_email: user.email,
            course_title: course.title,
            outcome: course.outcome,
            metadata: metadata
          }
        }
      end

      raise ProviderError, provider_error_message(response.status) unless response.success?

      normalize_issue_response(response.body)
    rescue Faraday::TimeoutError, Faraday::ConnectionFailed => error
      raise ProviderError, error.message
    end

    def fetch_certificate_status(provider_certificate_id:)
      response = @connection.get("/api/v1/certificates/#{provider_certificate_id}") do |request|
        request.headers['Authorization'] = "Bearer #{@api_key}" if @api_key.present?
      end

      raise ProviderError, provider_error_message(response.status) unless response.success?

      body = response.body.is_a?(Hash) ? response.body : {}
      {
        provider: body['provider'] || ENV.fetch('CERTIFICATE_PROVIDER_NAME', 'mock_certifier'),
        provider_certificate_id: body['provider_certificate_id'] || provider_certificate_id,
        verification_url: body['verification_url'],
        metadata: body['metadata'] || {}
      }
    rescue Faraday::TimeoutError, Faraday::ConnectionFailed => error
      raise ProviderError, error.message
    end

    private

    def normalize_issue_response(body)
      payload = body.is_a?(Hash) ? body : {}

      {
        provider: payload['provider'] || ENV.fetch('CERTIFICATE_PROVIDER_NAME', 'mock_certifier'),
        provider_certificate_id: payload.fetch('provider_certificate_id'),
        verification_url: payload.fetch('verification_url'),
        metadata: payload['metadata'] || {}
      }
    rescue KeyError => error
      raise ProviderError, error.message
    end

    def provider_error_message(status)
      "Certificate provider request failed with status #{status}"
    end
  end
end