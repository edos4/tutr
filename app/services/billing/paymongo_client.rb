module Billing
  class PaymongoClient
    BASE_URL = 'https://api.paymongo.com'.freeze

    def initialize(setting:, connection: nil)
      @setting = setting
      @connection = connection || Faraday.new(url: @setting.metadata['base_url'].presence || BASE_URL) do |faraday|
        faraday.request :json
        faraday.response :json, content_type: /json/
      end
    end

    def create_subscription(user:, plan:, payment_method_token: nil, metadata: {})
      response = request(
        :post,
        '/v1/subscriptions',
        data: {
          attributes: {
            payment_method: payment_method_token,
            plan: plan,
            metadata: metadata.merge(user_id: user.id, plan: plan.to_s)
          }
        }
      )

      normalize_subscription(response.body.fetch('data'))
    end

    def update_subscription(subscription:, plan:, payment_method_token: nil, metadata: {})
      response = request(
        :put,
        "/v1/subscriptions/#{subscription.provider_subscription_id}",
        data: {
          attributes: {
            payment_method: payment_method_token,
            plan: plan,
            metadata: metadata.merge(plan: plan.to_s)
          }
        }
      )

      normalize_subscription(response.body.fetch('data'))
    end

    def cancel_subscription(subscription:)
      response = request(:post, "/v1/subscriptions/#{subscription.provider_subscription_id}/cancel", data: { attributes: {} })

      normalize_subscription(response.body.fetch('data'))
    end

    def create_course_purchase(user:, course:, amount_cents:, currency:, payment_method_token: nil, metadata: {})
      response = request(
        :post,
        '/v1/checkout_sessions',
        data: {
          attributes: {
            payment_method_types: Array(payment_method_token.presence || 'card'),
            line_items: [
              {
                currency: currency.upcase,
                amount: amount_cents,
                name: course.title,
                quantity: 1
              }
            ],
            metadata: metadata.merge(course_id: course.id, user_id: user.id)
          }
        }
      )

      data = response.body.fetch('data')
      {
        provider_payment_id: data.fetch('id'),
        status: data.dig('attributes', 'status') || 'paid',
        amount_cents: amount_cents,
        currency: currency,
        paid_at: Time.current
      }
    end

    private

    def request(method, path, payload)
      response = @connection.public_send(method, path) do |req|
        req.headers['Accept'] = 'application/json'
        req.headers['Authorization'] = basic_auth_header(@setting.secret_key)
        req.body = payload
      end

      raise Billing::ProviderClient::BillingError, "Paymongo request failed with status #{response.status}" unless response.success?

      response
    end

    def normalize_subscription(data)
      attributes = data.fetch('attributes', {})
      {
        provider_subscription_id: data.fetch('id'),
        status: normalize_subscription_status(attributes['status']),
        current_period_start: time_from_unix(attributes['current_period_start'] || attributes['started_at']),
        current_period_end: time_from_unix(attributes['current_period_end']),
        canceled_at: time_from_unix(attributes['canceled_at'])
      }
    end

    def normalize_subscription_status(status)
      case status.to_s
      when 'active'
        'active'
      when 'past_due', 'unpaid'
        'past_due'
      when 'trialing'
        'trialing'
      else
        'canceled'
      end
    end

    def time_from_unix(value)
      return nil if value.blank?

      Time.at(value).utc
    end

    def basic_auth_header(secret_key)
      encoded = Base64.strict_encode64("#{secret_key}:")
      "Basic #{encoded}"
    end
  end
end